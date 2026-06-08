clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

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


%% REM quality effect on cycle band power (beta and iota)
section_header('REM quality effect on cycle band power')

CycleBands = {'Beta', 'Iota'};
Summary{end+1} = '== Cycle band power (LME per dataset) ==';

for BandIdx = 1:numel(CycleBands)
    Band = CycleBands{BandIdx};
    PowerCol = ['CustomPower_', Band];

    CycleTblFull = AllCycleData(isfinite(AllCycleData.(PowerCol)) & AllCycleData.CycleIdx ~= 1, :);
    CycleTblFull.Participant     = categorical(CycleTblFull.Participant);
    CycleTblFull.RecordingIndex  = categorical(CycleTblFull.RecordingIndex);
    CycleFormula = [PowerCol, ' ~ Group + Age + REMDur + CycleIdx + PrcntREM + ' ...
        '(1|Participant) + (1|Participant:RecordingIndex)'];
    fprintf('\nModel: %s\n', CycleFormula)

    for DatasetIdx = 1:numel(DatasetGroups)
        DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
        Tbl = CycleTblFull(ismember(CycleTblFull.Dataset, DataLabs), :);
        if height(Tbl) < 20
            fprintf('%s %s: too few bouts (N = %d), skipping.\n', ...
                DatasetLabels{DatasetIdx}, Band, height(Tbl));
            continue
        end
        Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age for interpretable main effects

        CycleLME = fitlme(Tbl, CycleFormula);

        fprintf('\n--- %s power, %s (N bouts = %d, N participants = %d) ---\n', ...
            Band, DatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));
        disp(CycleLME) % full model into the txt file

        % defer the concise term fragments to the end-of-script summary
        Terms = CycleLME.CoefficientNames;
        for TermIdx = 1:numel(Terms)
            Summary{end+1} = sprintf('  Cycle %s power, %s -- %s: %s', ...
                Band, DatasetLabels{DatasetIdx}, Terms{TermIdx}, ...
                lme_term_fragment(CycleLME, Terms{TermIdx})); %#ok<SAGROW>
        end
    end
end


%%  Group and age effects on main peak properties

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'UniqueMetadata')

BandLabels = fieldnames(Parameters.Bands);
section_header('Group and age effects on peak properties')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
PeakMeasureLabels = PeakMeasures;
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';
DatasetGroupCoef = {'Group_ADHD', 'Group_insomnia'}; % match the non-HC group per dataset

MetadataStat = Metadata;
% null peak properties for recordings without a detectable peak, so they
% don't contribute spurious zeros (Stats1.m logic, same threshold).
for MeasureIdx = 1:numel(PeakMeasures)
    Col = PeakMeasures{MeasureIdx};
    MetadataStat.(Col)(MetadataStat.R_PeakAmplitude_Iota < AmplitudeThreshold) = nan;
end

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % HC sorts first

% Prevalence outcome: TRUE if an above-threshold REM iota peak was
% detected on this recording. Uses R_PeakFrequency_Iota because the
% null-out loop above set it to NaN whenever R_PeakAmplitude_Iota was
% below threshold (or originally NaN, meaning no peak detected at all).
MetadataStat.HasIota = double(~isnan(MetadataStat.R_PeakFrequency_Iota));

Summary{end+1} = '== Peak properties & prevalence (LME/GLMM per dataset) ==';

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
    Summary{end+1} = sprintf('  iota prevalence (HasIota) -- Age: %s | Sex_m: %s | %s: %s', ...
        lme_term_fragment(DemoGLME, 'Age'), lme_term_fragment(DemoGLME, 'Sex_m'), ...
        GroupCoef, lme_term_fragment(DemoGLME, GroupCoef)); %#ok<SAGROW>
end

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
