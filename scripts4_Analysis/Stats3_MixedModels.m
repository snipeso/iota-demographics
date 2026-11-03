clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
SkipFirstCycle = false; % true excludes cycle 1 from cycle-power models and correlations

StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Capture the whole run (full model printouts under clear headers) into one
% txt file. Concise, copy-paste-ready fragments are also collected in
% Summary and reprinted to a freshly cleared command window at the very end.
% (Command-window markup is stripped from the file after diary off, below.)
DiaryFile = fullfile(StatsResultsFolder, 'Stats3_MixedModels_output.txt');
if isfile(DiaryFile); delete(DiaryFile); end
diary(DiaryFile)
Summary = {};

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');

% Copy adjusted identities to cycles while preserving recording indices.
[Keep, RowIdx] = ismember(AllCycleData.RecordingIndex, Metadata.RecordingIndex);
AllCycleData = AllCycleData(Keep, :);
RowIdx = RowIdx(Keep);
AllCycleData.Participant = Metadata.Participant(RowIdx);
AllCycleData.Session = Metadata.Session(RowIdx);

if SkipFirstCycle
    CycleKeep = AllCycleData.CycleIdx ~= 1;
else
    CycleKeep = true(height(AllCycleData), 1);
end


MetadataUniqueStats = MetadataUnique;

MetadataUniqueStats.HasIota = ~isnan(MetadataUniqueStats.R_PeakFrequency_Iota);
MetadataUniqueStats.Sex   = categorical(MetadataUniqueStats.Sex);
MetadataUniqueStats.Group(strcmp(MetadataUniqueStats.Group, 'HC')) = {'AA'}; % HAck to make sure controls are the base group
MetadataUniqueStats.Group = categorical(MetadataUniqueStats.Group);
MetadataUniqueStats.Lab = categorical(MetadataUniqueStats.Lab);

DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


%% Who actually has a peak or not
section_header('Proportion of participants with a peak')

Model = 'HasIota ~ Age + Sex + Group + Lab';
GLMHas = fitglm(MetadataUniqueStats, Model, 'Distribution', 'binomial');
bAge   = GLMHas.Coefficients.Estimate(strcmp(GLMHas.Coefficients.Row, 'Age'));
pAge   = GLMHas.Coefficients.pValue(strcmp(GLMHas.Coefficients.Row, 'Age'));
ORperYr = exp(bAge);
fprintf('\nLogistic regression: %s (binomial)\n', Model);
fprintf('  Odds ratio per year of age = %s, %s, Np = %s\n', ...
    num_string(ORperYr, 3), ['p ', p_relation_string(pAge)], n_string(GLMHas.NumObservations));

disp(GLMHas) % full model into the txt file

Summary{end+1} = '== Iota peak prevalence (whole sample) ==';
Summary{end+1} = sprintf('%s (binomial logistic): odds ratio per year of age = %s, p %s, Np = %s.', ...
    Model, num_string(ORperYr, 3), p_relation_string(pAge), n_string(GLMHas.NumObservations));


%% REM quality effect on cycle band power (beta and iota), combined across labs
% One combined LME per band. Fixed factors: Lab (KISPI vs Amsterdam) and a
% narrow/broad Bandwidth factor, the latter always derived from the iota peak
% bandwidth (R_PeakBandwidth_Iota) for BOTH the iota and beta models.
% Both Bandwidth x CycleIdx and Bandwidth x REMDur interactions are retained
% in the prespecified model, along with their main effects. Group is dropped because Lab now
% carries the cohort dimension and the two are confounded (ADHD only in KISPI,
% insomnia only in NIN). Recordings without an iota peak have no bandwidth and
% are excluded from both models.
section_header('REM quality effect on cycle band power')

CycleBands = {'Beta', 'Iota'};
SplitBandwidthValue = Parameters.SplitBandwidthValue;
KISPININDatasets = [Parameters.Datasets.KISPI, Parameters.Datasets.NIN];

FixedEffects = 'Lab + Age + Bandwidth + CycleIdx + REMDur + CycleIdx:Bandwidth + REMDur:Bandwidth';
RandomEffects = '(1|Participant) + (1|Participant:RecordingIndex)';

Summary{end+1} = '== Cycle band power (combined LME, narrow/broad Bandwidth interactions) ==';

CyclePowerModels = struct(); % store fitted models for the manuscript paragraph

% Use one pooled cycle-level reference sample for both bands. Standardize only
% the model tables, preserving AllCycleData's original units for other analyses.
CycleScaleKeep = CycleKeep & isfinite(AllCycleData.R_PeakBandwidth_Iota) & ...
    isfinite(AllCycleData.CycleIdx) & isfinite(AllCycleData.REMDur) & ...
    (isfinite(AllCycleData.CustomPower_Beta) | isfinite(AllCycleData.CustomPower_Iota));
CycleScalePredictors = {'CycleIdx', 'REMDur'};
CyclePredictorMeans = zeros(1, numel(CycleScalePredictors));
CyclePredictorSDs = zeros(1, numel(CycleScalePredictors));
for PredictorIdx = 1:numel(CycleScalePredictors)
    PredictorName = CycleScalePredictors{PredictorIdx};
    PredictorValues = AllCycleData.(PredictorName)(CycleScaleKeep);
    CyclePredictorMeans(PredictorIdx) = mean(PredictorValues);
    CyclePredictorSDs(PredictorIdx) = std(PredictorValues);
    assert(isfinite(CyclePredictorSDs(PredictorIdx)) && CyclePredictorSDs(PredictorIdx) > 0, ...
        'Cannot standardize %s: insufficient data or zero variation.', PredictorName);
end
CycleScalingNote = sprintf(['Cycle number and REM duration were z-scored using the same pooled cycle-level means and SDs for both bands ' ...
    '(cycle number: mean %.3g, SD %.3g; REM duration: mean %.3g min, SD %.3g min). ' ...
    'Power remains in periodic-power units; predictor coefficients are per 1 SD. ' ...
    'The bandwidth contrast is broad minus narrow at average cycle number and REM duration.'], ...
    CyclePredictorMeans(1), CyclePredictorSDs(1), CyclePredictorMeans(2), CyclePredictorSDs(2));
fprintf('%s\n', CycleScalingNote);
Summary{end+1} = CycleScalingNote;

for BandIdx = 1:numel(CycleBands)
    Band = CycleBands{BandIdx};
    PowerCol = ['CustomPower_', Band];

    % combined table: valid power, optional first-cycle exclusion,
    % and a defined iota bandwidth (needed for the narrow/broad split)
    Keep = isfinite(AllCycleData.(PowerCol)) & CycleKeep & ...
        isfinite(AllCycleData.R_PeakBandwidth_Iota);
    Tbl = AllCycleData(Keep, :);

    % categorical predictors
    Tbl.Participant    = categorical(Tbl.Participant);
    Tbl.RecordingIndex = categorical(Tbl.RecordingIndex);
    Tbl.Lab            = removecats(categorical(Tbl.Lab));
    BandwidthClass     = repmat("broad", height(Tbl), 1);
    BandwidthClass(Tbl.R_PeakBandwidth_Iota <= SplitBandwidthValue) = "narrow";
    Tbl.Bandwidth      = categorical(BandwidthClass, {'narrow', 'broad'});
    Tbl.Age            = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age
    for PredictorIdx = 1:numel(CycleScalePredictors)
        PredictorName = CycleScalePredictors{PredictorIdx};
        Tbl.(PredictorName) = (Tbl.(PredictorName) - CyclePredictorMeans(PredictorIdx)) ...
            ./ CyclePredictorSDs(PredictorIdx);
    end

    % Fit the prespecified model once, retaining both bandwidth interactions.
    CycleFormula = [PowerCol, ' ~ ', FixedEffects, ' + ', RandomEffects];
    CycleModel = fitlme(Tbl, CycleFormula, 'FitMethod', 'REML');

    % full model into the txt file
    fprintf('\n--- %s power, combined (cycles = %d, Np = %d) ---\n', ...
        Band, height(Tbl), numel(unique(Tbl.Participant)));
    fprintf('Prespecified model: %s\n', CycleFormula);
    disp(CycleModel) % full model saved into the txt file
    CyclePowerModels.(Band) = CycleModel; % for the manuscript paragraph

    % concise final-model description + betas/p for the end-of-script summary
    Summary{end+1} = sprintf('Prespecified model, %s cycle power: %s', Band, CycleFormula); %#ok<SAGROW>
    Coefs = CycleModel.Coefficients;
    for CoefIdx = 1:numel(Coefs.Name)
        if strcmp(Coefs.Name{CoefIdx}, '(Intercept)'); continue; end
        Summary{end+1} = sprintf('  %s: %s', Coefs.Name{CoefIdx}, ...
            lme_term_fragment(CycleModel, Coefs.Name{CoefIdx})); %#ok<SAGROW>
    end
end

%%% Manuscript paragraph: bandwidth / sleep-cycle / REM-duration effects on
% iota cycle power. Auto-assembled (see functions/stats_disp/cycle_power_report.m)
% from the prespecified Iota model so it can be pasted straight into the
% article and regenerated whenever the numbers change.
section_header('Iota cycle power -- manuscript paragraph')
CyclePowerParagraph = ['Cycle number and REM duration were z-scored; their coefficients express changes in periodic power per one standard deviation. ', ...
    cycle_power_report(CyclePowerModels.Iota)];
fprintf('%s\n\n', CyclePowerParagraph);
Summary{end+1} = '== Iota cycle power (manuscript paragraph) ==';
Summary{end+1} = CyclePowerParagraph;


%% Cycle iota power correlations vs REM duration and sleep cycle, by bandwidth
% Pearson correlations between custom iota power and the two within-recording
% predictors of the LME above (REM duration, sleep cycle index), computed
% separately for narrow- and broad-bandwidth recordings. First-cycle inclusion
% follows SkipFirstCycle and a defined iota bandwidth is required, matching the cycle-power
% LME. Each correlation is reported first for high-amplitude peaks (iota
% amplitude >= AmplitudeThreshold), then for the whole dataset.
section_header('Cycle iota power correlations (by bandwidth)')

AmplitudeThreshold  = Parameters.AmplitudeThreshold;
CorrPredictors      = {'REMDur', 'CycleIdx'};
CorrPredictorLabels = {'REM duration', 'sleep cycle'};

% combined table: valid iota power, optional first-cycle exclusion, defined iota bandwidth
% [MetadataNarrow, MetadataBroad] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota <=6, false, 2);
% 
% CorrKeep  = isfinite(AllCycleData.CustomPower_Iota) & CycleKeep & ...
%     isfinite(AllCycleData.R_PeakBandwidth_Iota) & ismember(AllCycleData.Participant, [MetadataNarrow.Participant; MetadataBroad.Participant]);


CorrKeep  = isfinite(AllCycleData.CustomPower_Iota) & CycleKeep & ...
    isfinite(AllCycleData.R_PeakBandwidth_Iota);

CorrTbl   = AllCycleData(CorrKeep, :);
IotaPower = CorrTbl.CustomPower_Iota;
IsNarrow  = CorrTbl.R_PeakBandwidth_Iota <= SplitBandwidthValue;
LargeAmp  = CorrTbl.R_PeakAmplitude_Iota >= AmplitudeThreshold;

BandwidthMasks = {IsNarrow, ~IsNarrow};
BandwidthNames = {'narrow', 'broad'};

for PredIdx = 1:numel(CorrPredictors)
    Predictor = CorrTbl.(CorrPredictors{PredIdx});
    fprintf('\n%s x iota cycle power:\n', CorrPredictorLabels{PredIdx});
    for BWIdx = 1:numel(BandwidthMasks)
        InBand   = BandwidthMasks{BWIdx};
        ValidAll = InBand & isfinite(Predictor) & isfinite(IotaPower);
        [rAll, pAll] = corr(Predictor(ValidAll), IotaPower(ValidAll));

        ValidBig = ValidAll & LargeAmp;
        if nnz(ValidBig) > 3
            [rBig, pBig] = corr(Predictor(ValidBig), IotaPower(ValidBig));
            FragBig = corr_fragment(rBig, pBig, nnz(ValidBig), 'cycles');
        else
            FragBig = '(too few high-amplitude peaks)';
        end

        fprintf('  %-6s bandwidth -- amp >= %.1f pp:  %s\n', ...
            BandwidthNames{BWIdx}, AmplitudeThreshold, FragBig);
        fprintf('  %-6s bandwidth -- whole dataset:  %s\n', ...
            BandwidthNames{BWIdx}, corr_fragment(rAll, pAll, nnz(ValidAll), 'cycles'));
    end
end


%%  Group and age effects on main peak properties

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'SigmoidsIntoREM', 'MetadataUnique')

BandLabels = fieldnames(Parameters.Bands);
section_header('Group and age effects on peak properties')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota', 'TimeREM'};
PeakMeasureLabels = PeakMeasures;
PeakMeasureKeys = {'Frequency', 'Amplitude', 'Bandwidth', 'REMTime'}; % struct keys for stored models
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
    ModelMetadata = MetadataStat(ismember(MetadataStat.Dataset, DataLabs), :);
    ModelMetadata.Age = ModelMetadata.Age - mean(ModelMetadata.Age, 'omitnan');
    % Make categorical *after* subsetting so unused levels (e.g.,
    % 'insomnia' in the KISPI subset) don't leave empty columns in the
    % design matrix and cause rank deficiency.
    ModelMetadata.Participant = removecats(categorical(ModelMetadata.Participant));
    ModelMetadata.Sex   = removecats(categorical(ModelMetadata.Sex));
    ModelMetadata.Group = removecats(categorical(ModelMetadata.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    DemoModels.(DatasetGroups{DatasetIdx}) = struct();

    fprintf('\n--- %s (Nr = %d, Np = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(ModelMetadata), numel(unique(ModelMetadata.Participant)));
    Summary{end+1} = sprintf(' %s:', DatasetLabels{DatasetIdx}); %#ok<SAGROW>

    % (i) Continuous peak measures
    for MeasureIdx = 1:numel(PeakMeasures)
        formula = [PeakMeasures{MeasureIdx}, DemoFormulaBase];
        try
            DemoLME = fitlme(ModelMetadata, formula);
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
        DemoGLME = fitglme(ModelMetadata, formula, 'Distribution', 'Binomial');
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
% Auto-assembled (see functions/stats_disp/demographics_report.m) so they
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
MetadataUniqueTransitions = MetadataUnique;
MetadataUniqueTransitions.Group(strcmp(MetadataUniqueTransitions.Group, 'HC')) = {'AA'};
MetadataUniqueTransitions.OnsetBeta = SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3);
MetadataUniqueTransitions.OnsetIota = SigmoidsIntoREM(:, strcmp(BandLabels, 'Iota'), 3);

OnsetBandLabels = {'Beta', 'Iota'};
OnsetCols       = {'OnsetBeta', 'OnsetIota'};

Summary{end+1} = '== Transition midpoints into REM (LME per dataset) ==';

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    MetadataUniqueModel = MetadataUniqueTransitions(ismember(MetadataUniqueTransitions.Dataset, DataLabs), :);
    MetadataUniqueModel.Age = MetadataUniqueModel.Age - mean(MetadataUniqueModel.Age, 'omitnan');
    % Re-categorize after subsetting to drop unused levels (same fix as
    % the peak-measures loop above).
    MetadataUniqueModel.Participant = removecats(categorical(MetadataUniqueModel.Participant));
    MetadataUniqueModel.Sex   = removecats(categorical(MetadataUniqueModel.Sex));
    MetadataUniqueModel.Group = removecats(categorical(MetadataUniqueModel.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    fprintf('\n  %s:\n', DatasetLabels{DatasetIdx});
    Summary{end+1} = sprintf(' %s:', DatasetLabels{DatasetIdx}); %#ok<SAGROW>
    for BandIdx = 1:numel(OnsetCols)
        formula = [OnsetCols{BandIdx}, DemoFormulaBase];
        try
            OnsetLME = fitlme(MetadataUniqueModel, formula);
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
[~, MetadataUniqueTopography] = adjust_metadata(MetadataManual);
% Drop 0 (no iota peak) and 10 (undefined peak), matching Figure 6.
ValidTopo = ~ismember(MetadataUniqueTopography.TopoType, [0 10]) & isfinite(MetadataUniqueTopography.Age);
TopoCat = categorical(MetadataUniqueTopography.TopoType(ValidTopo));
TopoAge = MetadataUniqueTopography.Age(ValidTopo);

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

    fprintf('\nTopography type ~ Age (Np = %s, %d categories):\n', ...
        n_string(numel(TopoAge)), nCats);
    fprintf('  Likelihood-ratio test of Age: chi2(%d) = %s, p %s\n', ...
        LRdf, num_string(LRstat), p_relation_string(LRp));

    Summary{end+1} = '== Topography type vs age ==';
    Summary{end+1} = sprintf(['Topography type depended on age (multinomial logistic, ' ...
        'likelihood-ratio test: chi2(%d) = %s, p %s, Np = %s); the effect %s.'], ...
        LRdf, num_string(LRstat), p_relation_string(LRp), n_string(numel(TopoAge)), sig_phrase(LRp));
catch ME
    fprintf('  Topography-type model failed (%s)\n', ME.message);
    Summary{end+1} = '== Topography type vs age ==';
    Summary{end+1} = sprintf('Topography-type model failed (%s)', ME.message);
end


%% NIN patient cohorts versus pooled healthy controls
% Preserve each patient's dataset, but use one common category for controls.
% The original Dataset and Group columns remain available for other analyses.
Metadata.DatasetPatients = cellstr(string(Metadata.Dataset));
Metadata.DatasetPatients(strcmp(Metadata.Group, 'HC')) = {'HC'};

MetadataNIN = Metadata(ismember(Metadata.Dataset, Parameters.Datasets.NIN), :);
MetadataNIN.HasIota = double(~isnan(MetadataNIN.R_PeakFrequency_Iota));
NoPeak = ~logical(MetadataNIN.HasIota);
MetadataNIN.R_PeakAmplitude_Iota(NoPeak) = nan;
MetadataNIN.R_PeakBandwidth_Iota(NoPeak) = nan;

% Explicit ordering makes pooled controls the reference for every cohort.
MetadataNIN.DatasetPatients = removecats(categorical(MetadataNIN.DatasetPatients, ...
    [{'HC'}, Parameters.Datasets.NIN]));
MetadataNIN.Participant = removecats(categorical(MetadataNIN.Participant));
MetadataNIN.Sex = removecats(categorical(MetadataNIN.Sex));
MetadataNIN.Age = MetadataNIN.Age - mean(MetadataNIN.Age, 'omitnan');

section_header('NIN patient cohorts versus pooled controls')
fprintf('\nNIN recordings by DatasetPatients (HC pools controls across cohorts):\n');
disp(table(categories(MetadataNIN.DatasetPatients), countcats(MetadataNIN.DatasetPatients), ...
    'VariableNames', {'DatasetPatients', 'Recordings'}))
Summary{end+1} = '== NIN patient cohorts versus pooled controls ==';

NINFormulaBase = ' ~ Age + DatasetPatients + Sex + (1|Participant)';
NINMeasures = {'HasIota', 'R_PeakAmplitude_Iota', ...
    'R_PeakFrequency_Iota', 'R_PeakBandwidth_Iota', 'N2_Exponent'};
NINLabels = {'Prevalence', 'Amplitude', 'Frequency', 'Bandwidth', 'Slope'};
NINModels = struct();

for MeasureIdx = 1:numel(NINMeasures)
    Formula = [NINMeasures{MeasureIdx}, NINFormulaBase];
    try
        if strcmp(NINMeasures{MeasureIdx}, 'HasIota')
            NINModel = fitglme(MetadataNIN, Formula, 'Distribution', 'Binomial');
        else
            NINModel = fitlme(MetadataNIN, Formula);
        end
    catch ME
        fprintf('  %s: model failed (%s)\n', NINLabels{MeasureIdx}, ME.message);
        Summary{end+1} = sprintf('  %s: model failed (%s)', ...
            NINLabels{MeasureIdx}, ME.message); %#ok<SAGROW>
        continue
    end

    fprintf('\n  %s (%s):\n', NINLabels{MeasureIdx}, Formula);
    disp(NINModel)
    NINModels.(NINLabels{MeasureIdx}) = NINModel;
    Summary{end+1} = sprintf('  %s -- %s', NINLabels{MeasureIdx}, Formula); %#ok<SAGROW>
    Coefs = NINModel.Coefficients;
    for CoefIdx = 1:numel(Coefs.Name)
        if strcmp(Coefs.Name{CoefIdx}, '(Intercept)'); continue; end
        Summary{end+1} = sprintf('    %s: %s', Coefs.Name{CoefIdx}, ...
            lme_term_fragment(NINModel, Coefs.Name{CoefIdx})); %#ok<SAGROW>
    end
end

% Plain-language cohort contrasts, with HC as the reference. Prevalence is
% reported as an odds ratio; the other coefficients are mean differences.
section_header('NIN patient cohorts -- results in words')
Summary{end+1} = ' NIN patient cohort interpretation (adjusted for age and sex):';
for DatasetIdx = 1:numel(Parameters.Datasets.NIN)
    Cohort = Parameters.Datasets.NIN{DatasetIdx};
    CoefName = ['DatasetPatients_', Cohort];
    for MeasureIdx = 1:numel(NINLabels)
        Label = NINLabels{MeasureIdx};
        if ~isfield(NINModels, Label); continue; end
        Coefs = NINModels.(Label).Coefficients;
        RowIdx = strcmp(Coefs.Name, CoefName);
        if ~any(RowIdx); continue; end

        Estimate = Coefs.Estimate(RowIdx);
        PValue = Coefs.pValue(RowIdx);
        if strcmp(Label, 'Prevalence')
            Effect = sprintf('odds ratio = %s, p %s', ...
                num_string(exp(Estimate), 2), p_relation_string(PValue));
            MeasureText = 'iota peak prevalence';
        else
            Effect = sprintf('estimated difference = %s, p %s', ...
                num_string(Estimate, 3), p_relation_string(PValue));
            MeasureText = ['iota peak ', lower(Label)];
        end

        if PValue < 0.05
            if Estimate > 0; Direction = 'higher'; else; Direction = 'lower'; end
            Sentence = sprintf(['Compared with pooled NIN controls, %s patients had %s %s ' ...
                'after adjustment for age and sex (%s).'], ...
                Cohort, Direction, MeasureText, Effect);
        else
            Sentence = sprintf(['Compared with pooled NIN controls, %s patients showed no clear ' ...
                'difference in %s after adjustment for age and sex (%s).'], ...
                Cohort, MeasureText, Effect);
        end
        fprintf('%s\n', Sentence);
        Summary{end+1} = Sentence; %#ok<SAGROW>
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Summary: append to the txt file, then show on a clean command window

section_header('SUMMARY (copy-paste ready)')
for LineIdx = 1:numel(Summary); disp(Summary{LineIdx}); end
diary off

% disp() of model objects embeds command-window markup (<strong>, hyperlinks)
% that plain-text readers show verbatim; strip it so the saved file is clean.
remove_console_markup(DiaryFile)

clc
section_header('SUMMARY (copy-paste ready)')
for LineIdx = 1:numel(Summary); disp(Summary{LineIdx}); end
fprintf('\nFull model printouts saved to:\n  %s\n', DiaryFile);
