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

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, false, 'Sessions');


MetadataStats = MetadataUnique;

MetadataStats.HasIota = ~isnan(MetadataStats.R_PeakFrequency_Iota);
MetadataStats.Sex   = categorical(MetadataStats.Sex);
MetadataStats.Group(strcmp(MetadataStats.Group, 'HC')) = {'AA'}; % HAck to make sure controls are the base group
MetadataStats.Group = categorical(MetadataStats.Group);
MetadataStats.Lab = categorical(MetadataStats.Lab);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


%% Who actually has a peak or not
section_header('Proportion of recordings with a peak')

Model = 'HasIota ~ Age + Sex + Group + Lab';
GLMHas = fitglm(MetadataStats, Model, 'Distribution', 'binomial');
bAge   = GLMHas.Coefficients.Estimate(strcmp(GLMHas.Coefficients.Row, 'Age'));
pAge   = GLMHas.Coefficients.pValue(strcmp(GLMHas.Coefficients.Row, 'Age'));
ORperYr = exp(bAge);
fprintf('\nLogistic regression: P ~ Age:\n'); % CLAUDETODO type the actual model
fprintf('  Odds ratio per year of age = %s, %s, N = %s\n', ...
    t_string(ORperYr, 3), ['p ', p_relation_string(pAge)], n_string(GLMHas.NumObservations));

GLMHas % print model in command window for saving
% ClaudeTODO: print out all the models with clear headings, save the text
% from the command window into a txt file in the stats folder. Then at the
% bottom, clear all the command window text, and display the easy to read
% text written so I can copy and paste directly into a paper the results
% One text file for the whole script, but with nice headers in between


%%


section_header('REM quality effect on cycles iota power')

CycleTblFull = AllCycleData(isfinite(AllCycleData.CustomPower_Iota) & AllCycleData.CycleIdx~=1, :); % & AllCycleData.R_PeakAmplitude_Iota > AmplitudeThreshold
CycleTblFull.Participant     = categorical(CycleTblFull.Participant);
CycleTblFull.RecordingIndex  = categorical(CycleTblFull.RecordingIndex);
CycleFormula = ['CustomPower_Iota ~ Group + Age  +  REMDur +  CycleIdx + PrcntREM +' ...
    '(1|Participant) + (1|Participant:RecordingIndex)'];

% CycleFormula = ['PrcntREM ~ Group + Age  +  CycleIdx + ' ...
%     '(1|Participant) + (1|Participant:RecordingIndex)'];
disp(CycleFormula)

DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};

for DatasetIdx = 1:numel(DatasetGroups) % CLAUDETODO loop through bands as well, but just do beta and iota
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = CycleTblFull(ismember(CycleTblFull.Dataset, DataLabs), :);
    if height(Tbl) < 20
        fprintf('%s: too few bouts (N = %d), skipping.\n', DatasetLabels{DatasetIdx}, height(Tbl));
        continue
    end
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age for interpretable main effects

    CycleLME = fitlme(Tbl, CycleFormula);

    fprintf('\n--- %s (N bouts = %d, N participants = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));
    Terms =  CycleLME.CoefficientNames;
    for TermIdx = 1:numel(Terms)
        fprintf('  %s: %s\n', Terms{TermIdx}, lme_term_fragment(CycleLME, Terms{TermIdx})); %n CLAUDETODO here and upwards, move these print stateemtns to the very end, after havng cleared the printing of the main models, so that I can see al in one go the important short information
    end
end



%%  Group and age effects on main peak properties

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'UniqueMetadata')

BandLabels = fieldnames(Parameters.Bands);
section_header('REM quality effect on cycles iota power')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
% PeakMeasures = {'N2_Power_Beta', 'N2_Power_Iota', 'N2_PeriodicPower_Beta', 'N2_Exponent', 'N2_Offset'};
PeakMeasureLabels = PeakMeasures   ;
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';
DatasetGroupCoef = {'Group_ADHD', 'Group_insomnia'}; % match the non-HC group per dataset

MetadataStat = Metadata;
% null peak properties for recordings without a detectable peak, so they
% don't contribute spurious zeros (Stats1.m logic, same threshold).
for MeasureIdx = 1:numel(PeakMeasures)
    Col = PeakMeasures{MeasureIdx};
    AmpCol = strrep(Col, 'PeakFrequency', 'PeakAmplitude');
    AmpCol = strrep(AmpCol, 'PeakBandwidth', 'PeakAmplitude');
    MetadataStat.(Col)(MetadataStat.R_PeakAmplitude_Iota < AmplitudeThreshold) = nan;
end

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % HC sorts first

% Prevalence outcome: TRUE if an above-threshold REM iota peak was
% detected on this recording. Uses R_PeakFrequency_Iota because the
% null-out loop above set it to NaN whenever R_PeakAmplitude_Iota was
% below threshold (or originally NaN, meaning no peak detected at all).
MetadataStat.HasIota = double(~isnan(MetadataStat.R_PeakFrequency_Iota));

DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};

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
        fprintf('    Age:    %s\n', lme_term_fragment(DemoLME, 'Age'));
        fprintf('    Sex_m:  %s\n', lme_term_fragment(DemoLME, 'Sex_m'));
        fprintf('    %s: %s\n', GroupCoef, lme_term_fragment(DemoLME, GroupCoef));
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
    fprintf('    Age:    %s\n', lme_term_fragment(DemoGLME, 'Age'));
    fprintf('    Sex_m:  %s\n', lme_term_fragment(DemoGLME, 'Sex_m'));
    fprintf('    %s: %s\n', GroupCoef, lme_term_fragment(DemoGLME, GroupCoef));
end

%%% Transition midpoints into REM, beta and iota, same demographic LME
fprintf('\n--- Transition midpoints (sigmoid Onset) into REM ---\n');
TM = UniqueMetadata;
TM.Group(strcmp(TM.Group, 'HC')) = {'AA'};
TM.OnsetBeta = SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3);
TM.OnsetIota = SigmoidsIntoREM(:, strcmp(BandLabels, 'Iota'), 3);

OnsetBandLabels = {'Beta', 'Iota'};
OnsetCols       = {'OnsetBeta', 'OnsetIota'};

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
    for BandIdx = 1:numel(OnsetCols)
        formula = [OnsetCols{BandIdx}, DemoFormulaBase];
        try
            OnsetLME = fitlme(Tbl, formula);
        catch ME
            fprintf('    %s: model failed (%s)\n', OnsetBandLabels{BandIdx}, ME.message);
            continue
        end
        fprintf('    %s sigmoid onset (%s):\n', OnsetBandLabels{BandIdx}, formula);
        fprintf('      Age:    %s\n', lme_term_fragment(OnsetLME, 'Age'));
        fprintf('      Sex_m:  %s\n', lme_term_fragment(OnsetLME, 'Sex_m'));
        fprintf('      %s: %s\n', GroupCoef, lme_term_fragment(OnsetLME, GroupCoef));
    end
end


% CLAUDETODO: also check for effects on topography type, based on Figure6.
% its a categorical variable.