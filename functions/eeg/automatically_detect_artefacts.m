function [AllArtefacts, ActualArtefacts, ArtefactLabels, KeepTime] = automatically_detect_artefacts(EEG, LineNoise, EpochLength, TotEpochs, MuscleThresholds, KeepTime)

if ~exist('KeepTime', 'var')
    KeepTime = struct();
end

% process EEG just enough to focus just on artifacts in ranges of
% interest
B = tic;
EEG_arti = pop_eegfiltnew(EEG, 0.5, []); % filter to frequency range of interest; this is so big artifact detection detects artefacts in relevant ranges
EEG_arti = sprep.line_filter(EEG_arti, LineNoise, false); % same, ignore artifacts that are just from excessive line noise. NB: this could be done directly on the EEG, but for fairness with other analyses, these mods to the EEG are only for the artefact detection

KeepTime.PrepEEGArti = toc(B);

% artifact detection done before rereferencing and after filtering
C = tic;
ArtefactsBig = sprep.detect.big_artefacts(EEG_arti);
KeepTime.ArtefactsBig = toc(C);

D = tic;
ArtefactsFlat = sprep.detect.flatishlines(EEG_arti);
KeepTime.ArtefactsFlat = toc(D);

E = tic;
ArtefactsDisconnected = sprep.detect.disconnected_channels(EEG_arti, EpochLength);
KeepTime.ArtefactsDisconnected = toc(E);


% set the really big artefacts to zero because they can spread their evil
% to other channels during rereferencing for later artefact detection
% based on average reference.
F = tic;
EEG_arti = sprep.eeg.zero_artefacts(EEG_arti, ArtefactsBig);

% artefact detection based on average reference

if exist("MuscleThresholds", 'var')
    ArtefactsMuscle = sprep.detect.muscle_bursts(EEG_arti, [20 45], MuscleThresholds);
else % use defaults
    ArtefactsMuscle = sprep.detect.muscle_bursts(EEG_arti);
end
KeepTime.ArtefactsMuscle = toc(F);

% artefacts based on correlation and difference with neighboring channels
G = tic;
[~, ArtefactsCorrelation, ArtefactsDifference] = sprep.detect.bad_channels_based_on_neighbors(EEG_arti);
KeepTime.ArtefactsNeighbors = toc(G);

% downsample artifacts to EEG scoring epochs (this could be more
% finegrained, but that takes longer)
H = tic;
AllArtefacts = {ArtefactsMuscle, ArtefactsCorrelation, ArtefactsDifference, ArtefactsBig,  ArtefactsFlat, ArtefactsDisconnected};
ArtefactLabels = {'Muscle', 'Correlation', 'Difference', 'Big', 'Flat', 'Unplugged'};
AllArtefactsDS = sprep.resample_artefacts(AllArtefacts, EEG.srate, EpochLength, size(EEG.data, 2), TotEpochs);
ActualArtefacts = sprep.merge_artefacts(AllArtefactsDS);

KeepTime.MergeArtefacts = toc(H);