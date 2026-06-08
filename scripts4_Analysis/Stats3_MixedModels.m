clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;

StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Capture the whole run (full model printouts under clear headers) into one
% txt file. Concise, copy-paste-ready fragments are also collected in
% Summary and reprinted to a freshly cleared command window at the very end.
DiaryFile = fullfile(StatsResultsFolder, 'Stats3_MixedModels_output.txt');
if isfile(DiaryFile); delete(DiaryFile); end
diary(DiaryFile)
Summary = {};

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, false, 'Sessions');


MetadataStats = MetadataUnique;

MetadataStats.HasIota = ~isnan(MetadataStats.R_PeakFrequency_Iota);
MetadataStats.Sex   = categorical(MetadataStats.Sex);
MetadataStats.Group(strcmp(MetadataStats.Group, 'HC')) = {'AA'}; % HAck to make sure controls are the base group
MetadataStats.Group = categorical(MetadataStats.Group);
MetadataStats.Lab = categorical(MetadataStats.Lab);

DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


%% Who actually has a peak or not
section_header('Proportion of recordings with a peak')

Model = 'HasIota ~ Age + Sex + Group + Lab';
GLMHas = fitglm(MetadataStats, Model, 'Distribution', 'binomial');
bAge   = GLMHas.Coefficients.Estimate(strcmp(GLMHas.Coefficients.Row, 'Age'));
pAge   = GLMHas.Coefficients.pValue(strcmp(GLMHas.Coefficients.Row, 'Age'));
ORperYr = exp(bAge);
fprintf('\nLogistic regression: %s (binomial)\n', Model);
fprintf('  Odds ratio per year of age = %s, %s, N = %s\n', ...
    num_string(ORperYr, 3), ['p ', p_relation_string(pAge)], n_string(GLMHas.NumObservations));

disp(GLMHas) % full model into the txt file

Summary{end+1} = '== Iota peak prevalence (whole sample) ==';
Summary{end+1} = sprintf('%s (binomial logistic): odds ratio per year of age = %s, p %s, N = %s.', ...
    Model, num_string(ORperYr, 3), p_relation_string(pAge), n_string(GLMHas.NumObservations));


%% REM quality effect on cycle band power (beta and iota), combined across labs
% One combined LME per band. Fixed factors: Lab (KISPI vs Amsterdam) and a
% narrow/broad Bandwidth factor, the latter always derived from the iota peak
% bandwidth (R_PeakBandwidth_Iota) for BOTH the iota and beta models. The
% Bandwidth x {CycleIdx, REMDur, PrcntREM} interactions are added to the full
% model and then pruned one at a time by backward selection on AIC (see
% select_lme_interactions). Main effects of all interacting predictors are kept
% throughout (principle of marginality). Group is dropped because Lab now
% carries the cohort dimension and the two are confounded (ADHD only in KISPI,
% insomnia only in NIN). Recordings without an iota peak have no bandwidth and
% are excluded from both models.
section_header('REM quality effect on cycle band power')

CycleBands = {'Beta', 'Iota'};
SplitBandwidthValue = Parameters.SplitBandwidthValue;
KISPININDatasets = [Parameters.Datasets.KISPI, Parameters.Datasets.NIN];

FixedMain = 'Lab + Age + Bandwidth + CycleIdx + REMDur + PrcntREM';
CandidateInteractions = {'CycleIdx:Bandwidth', 'REMDur:Bandwidth', 'PrcntREM:Bandwidth'};
RandomEffects = '(1|Participant) + (1|Participant:RecordingIndex)';

Summary{end+1} = '== Cycle band power (combined LME, narrow/broad Bandwidth interactions) ==';

for BandIdx = 1:numel(CycleBands)
    Band = CycleBands{BandIdx};
    PowerCol = ['CustomPower_', Band];

    % combined table: valid power, drop first cycle, KISPI + Amsterdam only,
    % and a defined iota bandwidth (needed for the narrow/broad split)
    Keep = isfinite(AllCycleData.(PowerCol)) & AllCycleData.CycleIdx ~= 1 & ...
        ismember(AllCycleData.Dataset, KISPININDatasets) & ...
        isfinite(AllCycleData.R_PeakBandwidth_Iota);
    Tbl = AllCycleData(Keep, :);
    if height(Tbl) < 20
        fprintf('%s: too few bouts (N = %d), skipping.\n', Band, height(Tbl));
        continue
    end

    % categorical predictors
    Tbl.Participant    = categorical(Tbl.Participant);
    Tbl.RecordingIndex = categorical(Tbl.RecordingIndex);
    Tbl.Lab            = removecats(categorical(Tbl.Lab));
    BandwidthClass     = repmat("broad", height(Tbl), 1);
    BandwidthClass(Tbl.R_PeakBandwidth_Iota <= SplitBandwidthValue) = "narrow";
    Tbl.Bandwidth      = categorical(BandwidthClass, {'narrow', 'broad'});
    Tbl.Age            = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age

    % full model, then prune the Bandwidth interactions by AIC
    Selected = select_lme_interactions(Tbl, PowerCol, FixedMain, ...
        CandidateInteractions, RandomEffects);

    % selection trail + final model into the txt file
    fprintf('\n--- %s power, combined (N bouts = %d, N participants = %d) ---\n', ...
        Band, height(Tbl), numel(unique(Tbl.Participant)));
    fprintf('Backward selection of Bandwidth interactions:\n');
    fprintf('  %s\n', Selected.Log{:});
    fprintf('Final model: %s\n', Selected.Formula);
    disp(Selected.Model) % final model saved into the txt file

    % concise final-model description + betas/p for the end-of-script summary
    Summary{end+1} = sprintf('Final best model, %s cycle power: %s', Band, Selected.Formula); %#ok<SAGROW>
    Coefs = Selected.Model.Coefficients;
    for CoefIdx = 1:numel(Coefs.Name)
        if strcmp(Coefs.Name{CoefIdx}, '(Intercept)'); continue; end
        Summary{end+1} = sprintf('  %s: %s', Coefs.Name{CoefIdx}, ...
            lme_term_fragment(Selected.Model, Coefs.Name{CoefIdx})); %#ok<SAGROW>
    end
end


%%  Group and age effects on main peak properties

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'UniqueMetadata')

BandLabels = fieldnames(Parameters.Bands);
section_header('Group and age effects on peak properties')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
PeakMeasureLabels = PeakMeasures;
PeakMeasureKeys = {'Frequency', 'Amplitude', 'Bandwidth'}; % struct keys for stored models
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';
DatasetGroupCoef = {'Group_ADHD', 'Group_insomnia'}; % match the non-HC group per dataset

MetadataStat = Metadata;
% Frequency is the anchor for "this recording has an iota peak": wherever the
% peak frequency is undefined, null the amplitude and bandwidth too, so all
% three peak-property models run on exactly the same recordings (consistent
% missingness). No amplitude-threshold filtering is applied here.
NoPeak = isnan(MetadataStat.R_PeakFrequency_Iota);
MetadataStat.R_PeakAmplitude_Iota(NoPeak) = nan;
MetadataStat.R_PeakBandwidth_Iota(NoPeak) = nan;

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % HC sorts first

% Prevalence outcome: TRUE if a REM iota peak was detected on this recording.
MetadataStat.HasIota = double(~isnan(MetadataStat.R_PeakFrequency_Iota));

Summary{end+1} = '== Peak properties & prevalence (LME/GLMM per dataset) ==';

DemoModels = struct(); % store fitted models for the manuscript-paragraph assembly

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = MetadataStat(ismember(MetadataStat.Dataset, DataLabs), :);
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan');
    % Make categorical *after* subsetting so unused levels (e.g.,
    % 'insomnia' in the KISPI subset) don't leave empty columns in the
    % design matrix and cause rank deficiency.
    Tbl.Participant = removecats(categorical(Tbl.Participant));
    Tbl.Sex   = removecats(categorical(Tbl.Sex));
    Tbl.Group = removecats(categorical(Tbl.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    DemoModels.(DatasetGroups{DatasetIdx}) = struct();

    fprintf('\n--- %s (N recordings = %d, N participants = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));
    Summary{end+1} = sprintf(' %s:', DatasetLabels{DatasetIdx}); %#ok<SAGROW>

    % (i) Continuous peak measures
    for MeasureIdx = 1:numel(PeakMeasures)
        formula = [PeakMeasures{MeasureIdx}, DemoFormulaBase];
        try
            DemoLME = fitlme(Tbl, formula);
        catch ME
            fprintf('  %s: model failed (%s)\n', PeakMeasures{MeasureIdx}, ME.message);
            continue
        end
        fprintf('\n  %s (%s):\n', PeakMeasureLabels{MeasureIdx}, formula);
        disp(DemoLME) % full model into the txt file
        DemoModels.(DatasetGroups{DatasetIdx}).(PeakMeasureKeys{MeasureIdx}) = DemoLME;
        Summary{end+1} = sprintf('  %s -- Age: %s | Sex_m: %s | %s: %s', ...
            PeakMeasureLabels{MeasureIdx}, lme_term_fragment(DemoLME, 'Age'), ...
            lme_term_fragment(DemoLME, 'Sex_m'), GroupCoef, ...
            lme_term_fragment(DemoLME, GroupCoef)); %#ok<SAGROW>
    end

    % (ii) Prevalence: binomial GLMM on HasIota
    formula = ['HasIota', DemoFormulaBase];
    try
        DemoGLME = fitglme(Tbl, formula, 'Distribution', 'Binomial');
    catch ME
        fprintf('  HasIota: model failed (%s)\n', ME.message);
        continue
    end
    fprintf('\n  iota peak prevalence (%s, binomial GLMM):\n', formula);
    disp(DemoGLME) % full model into the txt file
    DemoModels.(DatasetGroups{DatasetIdx}).Prevalence = DemoGLME;
    Summary{end+1} = sprintf('  iota prevalence (HasIota) -- Age: %s | Sex_m: %s | %s: %s', ...
        lme_term_fragment(DemoGLME, 'Age'), lme_term_fragment(DemoGLME, 'Sex_m'), ...
        GroupCoef, lme_term_fragment(DemoGLME, GroupCoef)); %#ok<SAGROW>
end

%%% Manuscript paragraphs: demographic effects on iota peak measures.
% Auto-assembled (see demographics_report at the bottom of the script) so they
% can be pasted straight into the article and regenerated whenever the numbers
% change: one paragraph for sex (Zurich then Amsterdam), one for ADHD (Zurich),
% one for insomnia (Amsterdam).
section_header('Demographic effects -- manuscript paragraphs')
DemoParagraphs = demographics_report(DemoModels);
for ParaIdx = 1:numel(DemoParagraphs)
    fprintf('%s\n\n', DemoParagraphs{ParaIdx});
end
Summary{end+1} = '== Demographic effects (manuscript paragraphs) ==';
Summary = [Summary, DemoParagraphs];


%%% Transition midpoints into REM, beta and iota, same demographic LME
section_header('Transition midpoints (sigmoid Onset) into REM')
TM = UniqueMetadata;
TM.Group(strcmp(TM.Group, 'HC')) = {'AA'};
TM.OnsetBeta = SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3);
TM.OnsetIota = SigmoidsIntoREM(:, strcmp(BandLabels, 'Iota'), 3);

OnsetBandLabels = {'Beta', 'Iota'};
OnsetCols       = {'OnsetBeta', 'OnsetIota'};

Summary{end+1} = '== Transition midpoints into REM (LME per dataset) ==';

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = TM(ismember(TM.Dataset, DataLabs), :);
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan');
    % Re-categorize after subsetting to drop unused levels (same fix as
    % the peak-measures loop above).
    Tbl.Participant = removecats(categorical(Tbl.Participant));
    Tbl.Sex   = removecats(categorical(Tbl.Sex));
    Tbl.Group = removecats(categorical(Tbl.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    fprintf('\n  %s:\n', DatasetLabels{DatasetIdx});
    Summary{end+1} = sprintf(' %s:', DatasetLabels{DatasetIdx}); %#ok<SAGROW>
    for BandIdx = 1:numel(OnsetCols)
        formula = [OnsetCols{BandIdx}, DemoFormulaBase];
        try
            OnsetLME = fitlme(Tbl, formula);
        catch ME
            fprintf('    %s: model failed (%s)\n', OnsetBandLabels{BandIdx}, ME.message);
            continue
        end
        fprintf('    %s sigmoid onset (%s):\n', OnsetBandLabels{BandIdx}, formula);
        disp(OnsetLME) % full model into the txt file
        Summary{end+1} = sprintf('  %s onset -- Age: %s | Sex_m: %s | %s: %s', ...
            OnsetBandLabels{BandIdx}, lme_term_fragment(OnsetLME, 'Age'), ...
            lme_term_fragment(OnsetLME, 'Sex_m'), GroupCoef, ...
            lme_term_fragment(OnsetLME, GroupCoef)); %#ok<SAGROW>
    end
end


%% Age effect on topography type (categorical outcome)
% Topography type is a nominal categorical variable (the manual scoring used
% in Figure 6). Test whether it depends on age with a multinomial logistic
% regression, using a likelihood-ratio test against an intercept-only model.
section_header('Age effect on topography type (multinomial logistic regression)')

load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual')
TopoMeta = unique_metadata(MetadataManual);
% Drop 0 (no iota peak) and 10 (undefined peak), matching Figure 6.
ValidTopo = ~ismember(TopoMeta.TopoType, [0 10]) & isfinite(TopoMeta.Age);
TopoCat = categorical(TopoMeta.TopoType(ValidTopo));
TopoAge = TopoMeta.Age(ValidTopo);

try
    [~, devFull] = mnrfit(TopoAge, TopoCat, 'model', 'nominal');

    % intercept-only deviance from category proportions (the null model)
    Counts  = countcats(TopoCat);
    Props   = Counts / sum(Counts);
    devNull = -2 * sum(Counts(Counts > 0) .* log(Props(Counts > 0)));

    nCats  = numel(categories(TopoCat));
    LRstat = devNull - devFull;   % chi-square for the per-category age slopes
    LRdf   = nCats - 1;
    LRp    = 1 - chi2cdf(LRstat, LRdf);

    fprintf('\nTopography type ~ Age (N = %s, %d categories):\n', ...
        n_string(numel(TopoAge)), nCats);
    fprintf('  Likelihood-ratio test of Age: chi2(%d) = %s, p %s\n', ...
        LRdf, num_string(LRstat), p_relation_string(LRp));

    Summary{end+1} = '== Topography type vs age ==';
    Summary{end+1} = sprintf(['Topography type depended on age (multinomial logistic, ' ...
        'likelihood-ratio test: chi2(%d) = %s, p %s, N = %s); the effect %s.'], ...
        LRdf, num_string(LRstat), p_relation_string(LRp), n_string(numel(TopoAge)), sig_phrase(LRp));
catch ME
    fprintf('  Topography-type model failed (%s)\n', ME.message);
    Summary{end+1} = '== Topography type vs age ==';
    Summary{end+1} = sprintf('Topography-type model failed (%s)', ME.message);
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Summary: append to the txt file, then show on a clean command window

section_header('SUMMARY (copy-paste ready)')
for LineIdx = 1:numel(Summary); disp(Summary{LineIdx}); end
diary off

clc
section_header('SUMMARY (copy-paste ready)')
for LineIdx = 1:numel(Summary); disp(Summary{LineIdx}); end
fprintf('\nFull model printouts saved to:\n  %s\n', DiaryFile);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Local functions: assemble the copy-paste manuscript paragraphs

function Paragraphs = demographics_report(Models)
% Build the manuscript paragraphs describing the demographic effects on the
% iota peak measures, one paragraph per factor:
%   1) sex      -- both datasets (Zurich/KISPI sentence, then Amsterdam/NIN)
%   2) ADHD     -- Zurich only
%   3) insomnia -- Amsterdam only
% Within each factor x dataset, the SIGNIFICANT measures are listed first (with
% their stats), then the non-significant ones, always in the order: prevalence,
% frequency, amplitude, bandwidth. The wording adapts to which measures come
% out significant, so the paragraphs regenerate verbatim when the numbers
% change. Edit the display names / contrast labels below to retune the prose.

Measures  = {'Prevalence', 'Frequency', 'Amplitude', 'Bandwidth'};
LongName  = {'the prevalence of iota', 'iota peak frequency', ...
             'iota peak amplitude', 'iota peak bandwidth'};
ShortName = {'prevalence', 'frequency', 'amplitude', 'bandwidth'};

Zurich    = 'the Zurich children''s dataset';
Amsterdam = 'the Amsterdam adult dataset';

% 1) sex: present in both datasets -> two sentences in one paragraph
Sex = struct('Coef', 'Sex_m', 'Factor', 'sex', ...
    'Contrast', 'females vs males', 'MentionDataset', true);
Paragraphs{1} = [ ...
    factor_sentence(Models.KISPI, Sex, Zurich,    Measures, LongName, ShortName), ' ', ...
    factor_sentence(Models.NIN,   Sex, Amsterdam, Measures, LongName, ShortName)];

% 2) ADHD: Zurich only
ADHD = struct('Coef', 'Group_ADHD', 'Factor', 'ADHD', ...
    'Contrast', 'controls vs ADHD', 'MentionDataset', false);
Paragraphs{2} = factor_sentence(Models.KISPI, ADHD, Zurich, Measures, LongName, ShortName);

% 3) insomnia: Amsterdam only
Insomnia = struct('Coef', 'Group_insomnia', 'Factor', 'insomnia', ...
    'Contrast', 'controls vs insomnia', 'MentionDataset', false);
Paragraphs{3} = factor_sentence(Models.NIN, Insomnia, Amsterdam, Measures, LongName, ShortName);
end


function S = factor_sentence(DatasetModels, Cfg, DatasetName, Measures, LongName, ShortName)
% One sentence describing the effect of Cfg.Factor across the (ordered)
% Measures in one dataset: significant measures first, then the rest. Each
% measure's stats string is taken from lme_term_fragment (beta, t, p, df).

nM = numel(Measures);
Found = false(1, nM);
Sig   = false(1, nM);
Str   = cell(1, nM);
for k = 1:nM
    if ~isfield(DatasetModels, Measures{k}); continue; end
    Model  = DatasetModels.(Measures{k});
    RowIdx = strcmp(Model.Coefficients.Name, Cfg.Coef);
    if ~any(RowIdx); continue; end
    Found(k) = true;
    Sig(k)   = Model.Coefficients.pValue(RowIdx) < 0.05;
    Str{k}   = lme_term_fragment(Model, Cfg.Coef);
end

if ~any(Found)
    S = sprintf('No %s model could be fit in %s.', Cfg.Factor, DatasetName);
    return
end

SigIdx = find(Found & Sig);
NonIdx = find(Found & ~Sig);

if ~isempty(SigIdx)
    % significant measures: long names, contrast label on the first one only
    Parts = cell(1, numel(SigIdx));
    for j = 1:numel(SigIdx)
        k = SigIdx(j);
        StatStr = Str{k};
        if j == 1 && ~isempty(Cfg.Contrast)
            StatStr = [Cfg.Contrast, ': ', StatStr];
        end
        Parts{j} = [LongName{k}, ' (', StatStr, ')'];
    end
    SigClause = strjoin(Parts, ', ');

    if Cfg.MentionDataset
        S = ['In ', DatasetName, ', there was a significant effect of ', ...
            Cfg.Factor, ' on ', SigClause];
    else
        S = ['There was a significant effect of ', Cfg.Factor, ' on ', SigClause];
    end

    if ~isempty(NonIdx)
        NonParts = cell(1, numel(NonIdx));
        for j = 1:numel(NonIdx)
            k = NonIdx(j);
            NonParts{j} = [ShortName{k}, ' (', Str{k}, ')'];
        end
        S = [S, ', but not ', join_or(NonParts)];
    end
    S = [S, '.'];
else
    % nothing significant: list every available measure in one parenthesis
    FoundIdx = find(Found);
    Parts = cell(1, numel(FoundIdx));
    for j = 1:numel(FoundIdx)
        k = FoundIdx(j);
        Parts{j} = [ShortName{k}, ': ', Str{k}];
    end
    AllClause = strjoin(Parts, '; ');
    if Cfg.MentionDataset
        S = ['The effect of ', Cfg.Factor, ' was never significant in ', ...
            DatasetName, ' (', AllClause, ').'];
    else
        S = ['The effect of ', Cfg.Factor, ' was never significant (', AllClause, ').'];
    end
end
end


function S = join_or(Parts)
% Join strings as "a, b, or c" ("a, or b" for two; "a" for one).
if numel(Parts) == 1
    S = Parts{1};
elseif numel(Parts) == 2
    S = [Parts{1}, ', or ', Parts{2}];
else
    S = [strjoin(Parts(1:end-1), ', '), ', or ', Parts{end}];
end
end
