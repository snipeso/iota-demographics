function [REMEEG, Cleaning] = sourceLocCleanREM(EEG, Artefacts, OriginalEpochs, Dataset, Parameters)
% Filter before cutting, interpolate matched copies, then optionally run ICA.
arguments
    EEG
    Artefacts
    OriginalEpochs
    Dataset
    Parameters
end

EpochLength = Parameters.EpochLengths.(Dataset);
EpochPoints = round(EpochLength*EEG.srate);
PaddingPoints = round(Parameters.REM.FilterPaddingSeconds*EEG.srate);
nEpochs = numel(OriginalEpochs);
BroadbandData = zeros(EEG.nbchan, EpochPoints, nEpochs, 'single');
TrainingData = BroadbandData;
InterpolatedArtefacts = false(EEG.nbchan, nEpochs);

% Filter contiguous selected runs with original surrounding data as padding.
RunStarts = [1, find(diff(OriginalEpochs)>1)+1];
RunEnds = [RunStarts(2:end)-1, nEpochs];
for RunIdx = 1:numel(RunStarts)
    EpochIndexes = RunStarts(RunIdx):RunEnds(RunIdx);
    FirstPoint = (OriginalEpochs(EpochIndexes(1))-1)*EpochPoints+1;
    LastPoint = OriginalEpochs(EpochIndexes(end))*EpochPoints;
    PaddedFirst = max(1, FirstPoint-PaddingPoints);
    PaddedLast = min(EEG.pnts, LastPoint+PaddingPoints);
    if ~isempty(EEG.event)
        BoundaryEvents = strcmpi(string({EEG.event.type}), 'boundary');
        Boundaries = [EEG.event(BoundaryEvents).latency];
        PreviousBoundary = Boundaries(Boundaries<FirstPoint);
        NextBoundary = Boundaries(Boundaries>LastPoint);
        if ~isempty(PreviousBoundary)
            PaddedFirst = max(PaddedFirst, ceil(max(PreviousBoundary)));
        end
        if ~isempty(NextBoundary)
            PaddedLast = min(PaddedLast, floor(min(NextBoundary)));
        end
    end
    PaddingData = EEG.data(:, PaddedFirst:PaddedLast);
    InvalidPoints = find(any(~isfinite(PaddingData), 1))+PaddedFirst-1;
    InvalidBefore = InvalidPoints(InvalidPoints<FirstPoint);
    InvalidAfter = InvalidPoints(InvalidPoints>LastPoint);
    if ~isempty(InvalidBefore)
        PaddedFirst = max(InvalidBefore)+1;
    end
    if ~isempty(InvalidAfter)
        PaddedLast = min(InvalidAfter)-1;
    end
    EEGRun = pop_select(EEG, 'point', [PaddedFirst PaddedLast]);
    EEGRun = sprep.eeg.line_filter(EEGRun, Parameters.LineNoise.(Dataset), false);
    EEGTraining = EEGRun;
    if Parameters.RunICA
        EEGTraining = sprep.highpass_eeg(EEGRun, ...
            Parameters.ICA.HighPassFilter, Parameters.ICA.Stopband);
    end
    KeepPoints = (FirstPoint-PaddedFirst+1):(LastPoint-PaddedFirst+1);
    EEGRun = pop_select(EEGRun, 'point', [KeepPoints(1) KeepPoints(end)]);
    EEGTraining = pop_select(EEGTraining, 'point', [KeepPoints(1) KeepPoints(end)]);
    RunArtefacts = Artefacts(:, OriginalEpochs(EpochIndexes));
    [EEGRun, ~, RunInterpolation] = sprep.interpolate_artefacts( ...
        EEGRun, RunArtefacts, EpochLength, Parameters.REM.MaxChannelsToInterpolate);
    [EEGTraining, ~] = sprep.interpolate_artefacts( ...
        EEGTraining, RunArtefacts, EpochLength, Parameters.REM.MaxChannelsToInterpolate);
    BroadbandData(:, :, EpochIndexes) = reshape(EEGRun.data, EEG.nbchan, EpochPoints, []);
    TrainingData(:, :, EpochIndexes) = reshape(EEGTraining.data, EEG.nbchan, EpochPoints, []);
    InterpolatedArtefacts(:, EpochIndexes) = RunInterpolation;
end
assert(all(isfinite(BroadbandData(:))) && all(isfinite(TrainingData(:))), ...
    'SourceLoc:FilteredMissingData', 'Filtering produced missing samples in retained REM.');

BroadbandData = BroadbandData-mean(BroadbandData, 1);
TrainingData = TrainingData-mean(TrainingData, 1);
REMEEG = eeg_emptyset;
REMEEG.data = reshape(BroadbandData, EEG.nbchan, []);
REMEEG.srate = EEG.srate;
REMEEG.chanlocs = EEG.chanlocs;
REMEEG.nbchan = EEG.nbchan;
REMEEG.pnts = size(REMEEG.data, 2);
REMEEG.trials = 1;
REMEEG.xmin = 0;
REMEEG.xmax = (REMEEG.pnts-1)/REMEEG.srate;
REMEEG = eeg_checkset(REMEEG);
Cleaning = struct();
Cleaning.RunICA = Parameters.RunICA;
Cleaning.InterpolatedArtefacts = InterpolatedArtefacts;

if Parameters.RunICA
    EEGTraining = REMEEG;
    EEGTraining.data = reshape(TrainingData, EEG.nbchan, []);
    EEGTraining = sprep.eeglab_ica(EEGTraining);
    Cleaning.ICAWeights = EEGTraining.icaweights;
    Cleaning.ICASphere = EEGTraining.icasphere;
    Cleaning.ICAChannelIndexes = EEGTraining.icachansind;
    Cleaning.ICLabel = EEGTraining.etc.ic_classification.ICLabel;
    EEGTraining.data = REMEEG.data;
    EEGTraining.icaact = [];
    EEGTraining = eeg_checkset(EEGTraining);
    REMEEG = sprep.eeg.remove_ica_artefacts(EEGTraining, Parameters.ICA.ArtefactTypes);
    % Keep the original component indexes, before pop_subcomp renumbers them.
    [~, ComponentClasses] = max(Cleaning.ICLabel.classifications, [], 2);
    ClassNames = string(Cleaning.ICLabel.classes);
    Cleaning.RejectedComponents = find(ismember(ClassNames(ComponentClasses), ...
        string(Parameters.ICA.ArtefactTypes)));
end

REMEEG.data = reshape(single(REMEEG.data), REMEEG.nbchan, EpochPoints, nEpochs);
REMEEG.trials = nEpochs;
REMEEG.pnts = EpochPoints;
REMEEG.xmin = 0;
REMEEG.xmax = (EpochPoints-1)/REMEEG.srate;
REMEEG.event = [];
REMEEG.epoch = [];
REMEEG.icaact = [];
REMEEG.data = REMEEG.data-mean(REMEEG.data, 1);
REMEEG = eeg_checkset(REMEEG);
assert(all(isfinite(REMEEG.data(:))), 'SourceLoc:CleanMissingData', ...
    'ICA/preparation produced missing samples.');
Covariance = cov(double(reshape(REMEEG.data, REMEEG.nbchan, []))');
Eigenvalues = eig(Covariance);
Cleaning.DataRank = nnz(Eigenvalues > max(Eigenvalues)*Parameters.Source.RankTolerance);

end
