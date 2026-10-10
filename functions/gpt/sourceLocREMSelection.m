function [EEG, Artefacts, OriginalEpochs, Info] = sourceLocREMSelection(EEG, Scoring, ArtefactFile, Dataset, Parameters)
% Match existing artifact masks to EEG, then keep the last clean REM epochs.
arguments
    EEG
    Scoring
    ArtefactFile
    Dataset
    Parameters
end

ArtifactData = load(ArtefactFile, 'AllArtefacts', 'ArtefactLabels', 'Chanlocs', 'Time');
EpochLength = Parameters.EpochLengths.(Dataset);
EpochPoints = round(EpochLength*EEG.srate);
nEpochs = min(numel(Scoring), floor(size(EEG.data, 2)/EpochPoints));
Info.IncompleteScoringEpochs = numel(Scoring)-nEpochs;
Scoring = Scoring(1:nEpochs);
assert(EEG.trials == 1, 'SourceLoc:ContinuousInput', 'Prep1 requires continuous original EEG.');

KeepArtefacts = ismember(ArtifactData.ArtefactLabels, Parameters.ArtefactLabels);
assert(any(KeepArtefacts), 'SourceLoc:ArtefactLabels', 'No expected artifact labels found.');
AllArtefacts = ArtifactData.AllArtefacts(KeepArtefacts);
AllArtefacts = sprep.resample_artefacts(AllArtefacts, EEG.srate, ...
    EpochLength, size(EEG.data, 2), nEpochs);
Artefacts = sprep.merge_artefacts(AllArtefacts);

EEGLabels = string({EEG.chanlocs.labels});
ArtifactLabels = string({ArtifactData.Chanlocs.labels});
KeepChannels = ismember(EEGLabels, string(Parameters.Channels.EEG));
KeepChannels(strcmpi(EEGLabels, 'Cz')) = false;
assert(any(KeepChannels), 'SourceLoc:Channels', 'No expected EGI EEG labels found.');
[Matched, ArtifactIndexes] = ismember(EEGLabels(KeepChannels), ArtifactLabels);
assert(all(Matched), 'SourceLoc:ArtifactChannels', 'Artifact and EEG channel labels do not match.');
Artefacts = Artefacts(ArtifactIndexes, :);
EEG = pop_select(EEG, 'channel', find(KeepChannels));
Info.MontageChanlocs = EEG.chanlocs; % Full EEG montage for reusable alignment.

REMEpochs = reshape(Scoring == Parameters.REM.ScoringIndex, 1, []);
assert(any(REMEpochs), 'SourceLoc:NoREM', 'No REM epochs found.');
BadChannels = mean(Artefacts(:, REMEpochs), 2) > Parameters.REM.CleanChannelProportion;
EEG = pop_select(EEG, 'nochannel', find(BadChannels));
Artefacts(BadChannels, :) = [];
assert(EEG.nbchan >= Parameters.MinChannels, ...
    'SourceLoc:FewChannels', 'Too few channels remain after artifact exclusion.');

CleanEpochs = REMEpochs & sum(Artefacts, 1) <= Parameters.REM.MaxChannelsToInterpolate;
% Missing samples and existing discontinuities cannot enter an ICA/PSD epoch.
for EpochIdx = find(CleanEpochs)
    Points = (EpochIdx-1)*EpochPoints+(1:EpochPoints);
    if any(~isfinite(EEG.data(:, Points)), 'all')
        CleanEpochs(EpochIdx) = false;
    end
end
if ~isempty(EEG.event)
    BoundaryEvents = strcmpi(string({EEG.event.type}), 'boundary');
    BoundaryEpochs = ceil([EEG.event(BoundaryEvents).latency]/EpochPoints);
    BoundaryEpochs = BoundaryEpochs(BoundaryEpochs>=1 & BoundaryEpochs<=nEpochs);
    CleanEpochs(BoundaryEpochs) = false;
end
Info.AvailableCleanREMMinutes = nnz(CleanEpochs)*EpochLength/60;
Info.EnoughCleanREM = Info.AvailableCleanREMMinutes >= Parameters.REM.MinMinutes;
OriginalEpochs = find(CleanEpochs);
MaxEpochs = floor(Parameters.REM.MaxMinutes*60/EpochLength);
OriginalEpochs = OriginalEpochs(max(1, numel(OriginalEpochs)-MaxEpochs+1):end);
Info.RetainedREMMinutes = numel(OriginalEpochs)*EpochLength/60;
Info.RemovedChannels = EEGLabels(KeepChannels);
Info.RemovedChannels = Info.RemovedChannels(BadChannels);
Info.EpochLength = EpochLength;

end
