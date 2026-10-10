function [ICAEEG, Cleaning] = sourceLocCleanREM(EEG, Dataset, Parameters)
% Filter the appended REM block and run one optional ICA decomposition.
arguments
    EEG
    Dataset
    Parameters
end

EpochLength = Parameters.EpochLengths.(Dataset);
EpochPoints = round(EpochLength*EEG.srate);
nEpochs = size(EEG.data, 3);
assert(all(isfinite(EEG.data(:))), 'SourceLoc:MissingData', ...
    'The selected REM block contains missing data.');

ICAEEG = eeg_emptyset;
ICAEEG.data = reshape(EEG.data, EEG.nbchan, []);
ICAEEG.srate = EEG.srate;
ICAEEG.chanlocs = EEG.chanlocs;
ICAEEG.nbchan = EEG.nbchan;
ICAEEG.pnts = size(ICAEEG.data, 2);
ICAEEG.trials = 1;
ICAEEG.xmin = 0;
ICAEEG.xmax = (ICAEEG.pnts-1)/ICAEEG.srate;
ICAEEG = eeg_checkset(ICAEEG);
ICAEEG = sprep.eeg.line_filter(ICAEEG, Parameters.LineNoise.(Dataset), false);
ICAEEG.data = ICAEEG.data-mean(ICAEEG.data, 1);
ICAEEG.ref = 'average';
Cleaning = struct();
Cleaning.RunICA = Parameters.RunICA;

if Parameters.RunICA
    EEGTraining = sprep.highpass_eeg(ICAEEG, ...
        Parameters.ICA.HighPassFilter, Parameters.ICA.Stopband);
    EEGTraining = sprep.eeglab_ica(EEGTraining);
    Cleaning.ICAWeights = EEGTraining.icaweights;
    Cleaning.ICASphere = EEGTraining.icasphere;
    Cleaning.ICAChannelIndexes = EEGTraining.icachansind;
    Cleaning.ICLabel = EEGTraining.etc.ic_classification.ICLabel;
    EEGTraining.data = ICAEEG.data;
    EEGTraining.icaact = [];
    EEGTraining = eeg_checkset(EEGTraining);
    ICAEEG = sprep.eeg.remove_ica_artefacts(EEGTraining, Parameters.ICA.ArtefactTypes);
    % Keep the original component indexes, before pop_subcomp renumbers them.
    [~, ComponentClasses] = max(Cleaning.ICLabel.classifications, [], 2);
    ClassNames = string(Cleaning.ICLabel.classes);
    Cleaning.RejectedComponents = find(ismember(ClassNames(ComponentClasses), ...
        string(Parameters.ICA.ArtefactTypes)));
end

% Save the same epoch-shaped input expected by reconstruction and PSDs.
ICAEEG.data = reshape(single(ICAEEG.data), ICAEEG.nbchan, EpochPoints, nEpochs);
ICAEEG.trials = nEpochs;
ICAEEG.pnts = EpochPoints;
ICAEEG.xmin = 0;
ICAEEG.xmax = (EpochPoints-1)/ICAEEG.srate;
ICAEEG.event = [];
ICAEEG.epoch = [];
ICAEEG.icaact = [];
ICAEEG.data = ICAEEG.data-mean(ICAEEG.data, 1);
ICAEEG = eeg_checkset(ICAEEG);
assert(all(isfinite(ICAEEG.data(:))), 'SourceLoc:CleanMissingData', ...
    'ICA/preparation produced missing samples.');

end
