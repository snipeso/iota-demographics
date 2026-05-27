% Fits sigmoid curves to beta and iota transitions into and out of REM sleep.
% Smoothed participant-averaged transitions are parameterized; onset/offset
% times are saved per participant for use in Figure 5 and Figure 6.
% Inputs:  Transitions.mat
% Outputs: TransitionSigmoids.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

AmplitudeThreshold = 0.1;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
RMSEThreshold = 1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', 'TransitionTime', 'UniqueMetadata', 'BandLabels')

TransitionMetadata = adjust_metadata(UniqueMetadata, false, SplitBandwidthValue);

for BandIdx = 1:numel(BandLabels)
    BandName = BandLabels{BandIdx};

    MetadataRM = TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    RM = all(TransitionsIntoREM(:, BandIdx, :)==0, 3);
    RM = RM | MetadataRM;

    TransitionsIntoREM(RM, BandIdx, :) = nan;
    RM = all(TransitionsOutofREM(:, BandIdx, :)==0, 3);
    RM = RM | MetadataRM;

    TransitionsOutofREM(RM, BandIdx, :) = nan;
end

SigmaIdx = find(strcmp(BandLabels, 'Sigma'), 1);

%%% sigmoid parameterization
SmootherTransitionsIntoREM  = movmean(TransitionsIntoREM,  5, 3, 'omitnan');
SmootherTransitionsOutofREM = movmean(TransitionsOutofREM, 5, 3, 'omitnan');

%%% Beta and Iota increase into REM, decrease out of REM
[SigmoidsIntoREM,  ModelsIntoREM]  = parameterize_transitions(SmootherTransitionsIntoREM, TransitionsIntoREM, TransitionTime, RMSEThreshold, 'increase');
[SigmoidsOutofREM, ModelsOutofREM] = parameterize_transitions(SmootherTransitionsOutofREM, TransitionsOutofREM, TransitionTime, RMSEThreshold, 'decrease');

%%% Sigma is NREM-specific: decreases into REM, increases out of REM
[SigmoidsIntoREM(:, SigmaIdx, :),  ModelsIntoREM(:, SigmaIdx, :)]   = parameterize_transitions(SmootherTransitionsIntoREM( :, SigmaIdx, :), TransitionsIntoREM( :, SigmaIdx, :), TransitionTime, RMSEThreshold, 'decrease');
[SigmoidsOutofREM(:, SigmaIdx, :), ModelsOutofREM(:, SigmaIdx, :)] = parameterize_transitions(SmootherTransitionsOutofREM(:, SigmaIdx, :), TransitionsOutofREM(:, SigmaIdx, :), TransitionTime, RMSEThreshold, 'increase');
clc


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Save

save(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'ModelsIntoREM', 'ModelsOutofREM', ...
    'TransitionMetadata', 'TransitionTime', 'BandLabels')

disp('Saved TransitionSigmoids.mat')
