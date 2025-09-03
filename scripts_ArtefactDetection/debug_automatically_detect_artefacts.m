function [AllArtefacts, ActualArtefacts, ArtefactLabels, KeepTime] = debug_automatically_detect_artefacts(EEG, LineNoise, EpochLength, TotEpochs, MuscleThresholds, KeepTime)

if ~exist('KeepTime', 'var')
    KeepTime = struct();
end

% artifact detection done before rereferencing and after filtering
C = tic;
ArtefactsBig = sprep.detect.big_artefacts(EEG);
KeepTime.ArtefactsBig = toc(C);

D = tic;
ArtefactsFlat = sprep.detect.flatishlines(EEG);
KeepTime.ArtefactsFlat = toc(D);


EEG = sprep.eeg.zero_artefacts(EEG, ArtefactsBig);

% artefact detection based on average reference

% downsample artifacts to EEG scoring epochs (this could be more
% finegrained, but that takes longer)
H = tic;
AllArtefacts = {ArtefactsBig,  ArtefactsFlat};
ArtefactLabels = { 'Big', 'Flat'};
AllArtefactsDS = sprep.resample_artefacts(AllArtefacts, EEG.srate, EpochLength, size(EEG.data, 2), TotEpochs);
ActualArtefacts = sprep.merge_artefacts(AllArtefactsDS);

KeepTime.MergeArtefacts = toc(H);