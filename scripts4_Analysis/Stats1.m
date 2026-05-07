% Mixed-effects models for iota peak properties (amplitude, bandwidth,
% frequency) as a function of Age, Sex, and Group. Run after Figure3_TheSolution
% so that Metadata, Metadata1, Metadata2, MetadataUnique_OG, and Parameters
% are already in the workspace (Stats1 is designed to run without clear).
clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Prepare stats table

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'ModelsIntoREM', 'ModelsOutofREM', ...
    'TransitionMetadata', 'TransitionTime', 'BandLabels')

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata');
[Metadata] = adjust_metadata(Metadata, true);


MetadataStat = Metadata;

%%% null out peak properties for recordings with no detectable peak
MetadataStat.R_PeakFrequency_Iota(MetadataStat.R_PeakAmplitude_Iota < Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakBandwidth_Iota(MetadataStat.R_PeakAmplitude_Iota < Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakFrequency_Beta(MetadataStat.R_PeakAmplitude_Beta < Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakBandwidth_Beta(MetadataStat.R_PeakAmplitude_Beta < Parameters.AmplitudeThreshold) = nan;

%%% make HC the reference category by renaming it to sort first alphabetically
MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'};
MetadataStat.Participant = categorical(MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
MetadataStat.Group = categorical(MetadataStat.Group);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Mixed-effects models

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota'};
% Measures = {'R_PeakBandwidth_Beta', 'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta'};
FormulaString = ' ~ Sex + Age + Group + (1|Participant)';
% TODO: run top-down model reduction (Age*Sex*Group vs two-way interactions)
% Split into <20 and >20; run ADHD and insomnia separately.

for MeasureIdx = 1:numel(Measures)
    formula = [Measures{MeasureIdx}, FormulaString];
    Model = fitlme(MetadataStat, formula);

    disp('   ')
    disp(['____________________ ', Measures{MeasureIdx}, ' ____________________'])
    disp(formula)
    disp_mixed_stat(Model, 'Age')
    disp_mixed_stat(Model, 'Group_ADHD')
    disp_mixed_stat(Model, 'Group_insomnia')
    disp_mixed_stat(Model, 'Sex_m')
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Follow-up: ADHD vs controls iota bandwidth

[MetadataPatients, MetadataControls] = match_participants(MetadataUnique_OG, strcmp(MetadataUnique_OG.Group, 'ADHD'), true);
[h, p, c, stats] = ttest2(MetadataControls.R_PeakBandwidth_Iota, MetadataPatients.R_PeakBandwidth_Iota);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% ICC: iota frequency across sessions

Matrix = [Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota];

Matrix(any(isnan(Matrix), 2) | Metadata1.R_PeakAmplitude_Iota < Parameters.AmplitudeThreshold | Metadata2.R_PeakAmplitude_Iota < Parameters.AmplitudeThreshold, :) = [];

[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix, 'A-1', .05);
disp(['ICC: ', num2str(round(ICCValue, 2)), ' [', num2str(round(LowerCI, 2)), '-', num2str(round(UpperCI, 2)), ']'])
