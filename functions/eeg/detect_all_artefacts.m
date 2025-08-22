function Artefacts = detect_all_artefacts(EEG, LineNoise, EpochLength)

EEG_arti = pop_eegfiltnew(EEG, 0.5, []); % filter to frequency range of interest; this is so big artifact detection detects artefacts in relevant ranges
EEG_arti = sprep.line_filter(EEG_arti, LineNoise, false); % same, ignore artifacts that are just from excessive line noise. NB: this could be done directly on the EEG, but for fairness with other analyses, these mods to the EEG are only for the artefact detection

% artifact detection done before rereferencing and after filtering
ArtefactsBig = sprep.detect.big_artefacts(EEG_arti);
ArtefactsFlat = sprep.detect.flatishlines(EEG_arti);
ArtefactsDisconnected = sprep.detect.disconnected_channels(EEG_arti, EpochLength);

% set the really big artefacts to zero because they can spread their evil
% to other channels during rereferencing for later artefact detection
% based on average reference.
EEG_arti = sprep.eeg.zero_artefacts(EEG_arti, ArtefactsBig);

% artefact detection based on average reference
ArtefactsMuscle = sprep.detect.muscle_bursts(EEG_arti);
[~, ArtefactsCorrelation, ArtefactsDifference] = sprep.detect.bad_channels_based_on_neighbors(EEG_arti);

% downsample artifacts to EEG scoring epochs (this could be more
% finegrained, but that takes longer)
AllArtefacts = {ArtefactsMuscle, ArtefactsCorrelation, ArtefactsDifference, ArtefactsBig,  ArtefactsFlat, ArtefactsDisconnected};
ArtefactLabels = {'Muscle', 'Correlation', 'Difference', 'Big', 'Flat', 'Unplugged'};
AllArtefacts = sprep.resample_artefacts(AllArtefacts, EEG.srate, EpochLength, size(EEG.data, 2), numel(Scoring));
ActualArtefacts = sprep.merge_artefacts(AllArtefacts);

% remove artefacts with holes
Artefacts = sprep.adjust_artefacts_for_holes(ActualArtefacts, EEG_arti.chanlocs);
