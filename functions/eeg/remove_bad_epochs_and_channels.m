function Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, ...
    MaxChannelsToInterpolate, MinEpochs, MinGapEpochs)
% Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, MaxChannelsToInterpolate, MinEpochs, MinGapEpochs) - Apply data quality thresholds to artifacts
%
% DESCRIPTION: Applies quality control thresholds to artifact matrix. Removes
% channels with insufficient clean data, fills small gaps between artifacts,
% and excludes epochs with too many bad channels for reliable interpolation.
%
% INPUTS:
%   Artefacts - logical matrix, artifact detections [channels x epochs]
%   Chanlocs - struct array, EEGLAB channel location information
%   MaxChannelsToInterpolate - numeric, max bad channels per epoch 
%   MinEpochs - numeric, minimum clean epochs required per channel
%   MinGapEpochs - numeric, minimum gap size to preserve between artifacts
%
% OUTPUTS:
%   Artefacts - logical matrix, updated artifact matrix after QC
%
% from episl-preprocessing, by Sophia Snipes, 2025

% remove clean data if it's a small gap in between artefacts
Artefacts = sprep.close_channel_gaps(Artefacts, MinGapEpochs);

disp('Light preprocessing of EEG')
% remove all of channel if there's not enough clean data
Artefacts(sum(~Artefacts, 2)<MinEpochs, :) = true;

% identify epochs where channels don't have enough clean neighbors
Artefacts = sprep.adjust_artefacts_for_holes(Artefacts, Chanlocs);

% remove epochs without enough channels
Artefacts(:, sum(Artefacts, 1)>MaxChannelsToInterpolate) = true;