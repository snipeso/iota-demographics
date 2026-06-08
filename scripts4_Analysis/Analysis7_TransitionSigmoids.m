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

RMSEThreshold = 1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', 'TransitionTime', 'UniqueMetadata', 'BandLabels')

SigmaIdx = find(strcmp(BandLabels, 'Sigma'), 1);

%%% Beta and Iota increase into REM, decrease out of REM 
[SigmoidsIntoREM,  ModelsIntoREM]  = parameterize_transitions(TransitionsIntoREM, TransitionsIntoREM, TransitionTime, RMSEThreshold, 'increase');
[SigmoidsOutofREM, ModelsOutofREM] = parameterize_transitions(TransitionsOutofREM, TransitionsOutofREM, TransitionTime, RMSEThreshold, 'decrease');

%%% Sigma is NREM-specific: decreases into REM, increases out of REM
[SigmoidsIntoREM(:, SigmaIdx, :),  ModelsIntoREM(:, SigmaIdx, :)]   = parameterize_transitions(TransitionsIntoREM( :, SigmaIdx, :), TransitionsIntoREM( :, SigmaIdx, :), TransitionTime, RMSEThreshold, 'decrease');
[SigmoidsOutofREM(:, SigmaIdx, :), ModelsOutofREM(:, SigmaIdx, :)] = parameterize_transitions(TransitionsOutofREM(:, SigmaIdx, :), TransitionsOutofREM(:, SigmaIdx, :), TransitionTime, RMSEThreshold, 'increase');
clc

%CLAUDETODO: move this code into Analysis6, so that all the transition
%procesing is done togrther. save all the cache data into the same cache
%file.

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Save

save(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'ModelsIntoREM', 'ModelsOutofREM', ...
    'UniqueMetadata', 'TransitionTime', 'BandLabels')

disp('Saved TransitionSigmoids.mat')
