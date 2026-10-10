function [ICAEEG, Cleaning] = sourceLocCleanEEG(EEG, Dataset, Parameters)
% Filter the appended sleep-stage block and run one optional ICA decomposition.
arguments
    EEG
    Dataset
    Parameters
end

assert(all(isfinite(EEG.data(:))), 'SourceLoc:MissingData', ...
    'The selected stage block contains missing data.');

ICAEEG = eeg_emptyset;
ICAEEG.data = EEG.data;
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

% Keep continuous channels-by-samples data for manual EEGLAB inspection.
ICAEEG.data = single(ICAEEG.data);
ICAEEG.trials = 1;
ICAEEG.pnts = size(ICAEEG.data, 2);
ICAEEG.xmin = 0;
ICAEEG.xmax = (ICAEEG.pnts-1)/ICAEEG.srate;
ICAEEG.event = [];
ICAEEG.epoch = [];
ICAEEG.icaact = [];
ICAEEG.data = ICAEEG.data-mean(ICAEEG.data, 1);
ICAEEG = eeg_checkset(ICAEEG);
assert(all(isfinite(ICAEEG.data(:))), 'SourceLoc:CleanMissingData', ...
    'ICA/preparation produced missing samples.');

end
