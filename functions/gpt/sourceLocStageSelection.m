function [StageEEG, OriginalEpochs, CleanStageMinutes, MontageChanlocs, RemovedChannels] = sourceLocStageSelection(EEG, Scoring, Artefacts, Chanlocs, Dataset, Parameters)
% Select the last relatively clean epochs of the requested sleep stage.
arguments
    EEG
    Scoring
    Artefacts
    Chanlocs
    Dataset
    Parameters
end

EpochLength = Parameters.EpochLengths.(Dataset);
EpochPoints = round(EpochLength*EEG.srate);
assert(EEG.trials == 1, 'SourceLoc:ContinuousInput', 'Prep1 requires continuous original EEG.');
nEpochs = numel(Scoring);
assert(size(Artefacts, 2) == nEpochs && size(Artefacts, 1) == numel(Chanlocs), ...
    'SourceLoc:ArtifactDimensions', 'Expected one artifact column per scoring epoch and one row per channel.');
assert(size(EEG.data, 2) >= nEpochs*EpochPoints, ...
    'SourceLoc:IncompleteEEG', 'EEG is shorter than the saved scoring epochs.');

EEGLabels = string({EEG.chanlocs.labels});
ArtifactLabels = string({Chanlocs.labels});
KeepChannels = ismember(EEGLabels, string(Parameters.Channels.EEG));
KeepChannels(strcmpi(EEGLabels, 'Cz')) = false;
assert(any(KeepChannels), 'SourceLoc:Channels', 'No expected EGI EEG labels found.');
[Matched, ArtifactIndexes] = ismember(EEGLabels(KeepChannels), ArtifactLabels);
assert(all(Matched), 'SourceLoc:ArtifactChannels', 'Artifact and EEG channel labels do not match.');
Artefacts = Artefacts(ArtifactIndexes, :);
MontageChanlocs = EEG.chanlocs(KeepChannels);

StageEpochs = reshape(Scoring == Parameters.Stage.ScoringIndex, 1, []);
CleanEpochs = StageEpochs & sum(Artefacts, 1) <= Parameters.Stage.MaxBadChannelsPerEpoch;
CleanStageMinutes = nnz(CleanEpochs)*EpochLength/60;
OriginalEpochs = find(CleanEpochs);
MaxEpochs = floor(Parameters.Stage.MaxMinutes*60/EpochLength);
OriginalEpochs = OriginalEpochs(max(1, numel(OriginalEpochs)-MaxEpochs+1):end);

% Assess channels only within the selected stage block. Occasional artifacts
% below this threshold remain in the data; there is no interpolation.
BadChannels = mean(Artefacts(:, OriginalEpochs), 2) > Parameters.Stage.MaxBadEpochProportion;
RemovedChannels = EEGLabels(KeepChannels);
RemovedChannels = RemovedChannels(BadChannels);
ChannelIndexes = find(KeepChannels);
ChannelIndexes(BadChannels) = [];

% Append whole epochs in their original chronological order.
Points = (OriginalEpochs(:)'-1)*EpochPoints + (1:EpochPoints)';
StageEEG = eeg_emptyset;
StageEEG.data = EEG.data(ChannelIndexes, Points(:));
StageEEG.srate = EEG.srate;
StageEEG.chanlocs = EEG.chanlocs(ChannelIndexes);
StageEEG.nbchan = numel(ChannelIndexes);
StageEEG.pnts = size(StageEEG.data, 2);
StageEEG.trials = 1;
StageEEG.xmin = 0;
StageEEG.xmax = (StageEEG.pnts-1)/EEG.srate;
StageEEG.ref = EEG.ref;

end
