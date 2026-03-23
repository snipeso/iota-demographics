% this script gathers the information of how EEG power bands change at the
% transitions into and out of stable REM sleep.

% for each file, identify a continuous REM bout of at least 10 minutes
% long, of which the prior 5 minutes are not REM. Get the periodic power values, averaged into costom bands based on
% REM sleep peaks, as in Analysis3. for each bout, carve out a channel x
% time x band matrix +-3 minutes around the transition into REM, then upsample time to being 10 second epochs (the
% original EpochLength is variable per dataset and saved in the
% Parameters). Then save it all into a Recording x Channel x Time x Band
% matrix, averaging the transitions from the multiple REM bouts within each
% night. Repeat the process for transitions out of REM (note, the
% requirement that the REM bout needs to be 10 minute continuous is the
% same, but now the requirement is the 5 minutes after the REM bout are
% continuously not REM). so there should be two matrices, one
% TransitionsIntoREM and TransitionsOutofREM provide a time vector, and
% save the Metadata table so it can be used to index the recordings.


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;
Channels = Parameters.Channels;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);

SourcePower = fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheName = 'Transitions.mat';

MinBoutMinutes = 10;
FlankMinutes = 5;
WindowMinutes = 3;
TargetEpochLength = 10; % seconds


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes')

Metadata = fix_nin_sessions(Metadata);
Metadata = assign_unique_session(Metadata);

nRecordings = size(Metadata, 1);
nBands = numel(BandLabels);
WindowSeconds = WindowMinutes*60;
TransitionTime = (-WindowSeconds + TargetEpochLength/2):TargetEpochLength:(WindowSeconds - TargetEpochLength/2);

Metadata.nTransitionsIntoREM = zeros(nRecordings, 1);
Metadata.nTransitionsOutofREM = zeros(nRecordings, 1);
Metadata.nStableTransitionsOutofREM = zeros(nRecordings, 1);
Metadata.nUnstableTransitionsOutofREM = zeros(nRecordings, 1);
Metadata.Exists = false(nRecordings, 1);

TransitionsIntoREM = [];
TransitionsOutofREM = [];
StableTransitionsOutofREM = [];
UnstableTransitionsOutofREM = [];
OutofREMTransitionsByBout = [];
OutofREMTransitionMetadata = table();
Chanlocs = [];

REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs')

    if isempty(PeriodicPower)
        continue
    end

    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

    EpochLength = Parameters.EpochLengths.(Dataset);
    BandPower = compute_custom_band_power(PeriodicPower, FrequenciesPeriodic, Metadata, RecordingIdx, Bands, BandLabels, Channels, Chanlocs);

    isREM = Scoring == REMStageIdx;
    [Starts, Ends] = sprep.utils.data2windows(isREM);
    Durations = Ends - (Starts-1);

    MinBoutEpochs = ceil(MinBoutMinutes*60/EpochLength);
    FlankEpochs = ceil(FlankMinutes*60/EpochLength);
    PostWindowEpochs = ceil(WindowSeconds/EpochLength);

    Starts = Starts(Durations>=MinBoutEpochs);
    Ends = Ends(Durations>=MinBoutEpochs);

    IntoTransitions = [];
    OutofTransitions = [];
    StableOutofTransitions = [];
    UnstableOutofTransitions = [];

    for BoutIdx = 1:numel(Starts)
        Start = Starts(BoutIdx);
        End = Ends(BoutIdx);

        if Start > FlankEpochs && all(~isREM(Start-FlankEpochs:Start-1))
            Transition = extract_transition(BandPower, Start, EpochLength, TransitionTime, true);
            IntoTransitions = cat(4, IntoTransitions, Transition);
        end

        if End <= numel(isREM)-FlankEpochs && all(~isREM(End+1:End+FlankEpochs))
            Transition = extract_transition(BandPower, End, EpochLength, TransitionTime, false);
            OutofTransitions = cat(4, OutofTransitions, Transition);
        end

        if End <= numel(isREM)-PostWindowEpochs
            Transition = extract_transition(BandPower, End, EpochLength, TransitionTime, false);
            PostWindowScores = isREM(End+1:End+PostWindowEpochs);
            PostWindowREMProp = mean(PostWindowScores);
            IsStable = ~any(PostWindowScores);

            if IsStable
                StableOutofTransitions = cat(4, StableOutofTransitions, Transition);
            else
                UnstableOutofTransitions = cat(4, UnstableOutofTransitions, Transition);
            end

            OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, reshape(Transition, 1, size(Transition, 1), size(Transition, 2), size(Transition, 3)));

            Row = Metadata(RecordingIdx, :);
            Row.RecordingIdx = RecordingIdx;
            Row.BoutIdx = BoutIdx;
            Row.BoutStart = Start;
            Row.BoutEnd = End;
            Row.BoutDurationEpochs = (End-Start)+1;
            Row.EpochLength = EpochLength;
            Row.PostWindowEpochs = PostWindowEpochs;
            Row.PostWindowREMEpochs = nnz(PostWindowScores);
            Row.PostWindowREMProp = PostWindowREMProp;
            Row.PostWindowREMPercent = 100*PostWindowREMProp;
            Row.Stable = IsStable;
            OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata, Row);
        end
    end

    if ~isempty(IntoTransitions)
        TransitionsIntoREM(RecordingIdx, :, :, :) = mean(IntoTransitions, 4, 'omitnan');
        Metadata.nTransitionsIntoREM(RecordingIdx) = size(IntoTransitions, 4);
    end

    if ~isempty(OutofTransitions)
        TransitionsOutofREM(RecordingIdx, :, :, :) = mean(OutofTransitions, 4, 'omitnan');
        Metadata.nTransitionsOutofREM(RecordingIdx) = size(OutofTransitions, 4);
    end

    if ~isempty(StableOutofTransitions)
        StableTransitionsOutofREM(RecordingIdx, :, :, :) = mean(StableOutofTransitions, 4, 'omitnan');
        Metadata.nStableTransitionsOutofREM(RecordingIdx) = size(StableOutofTransitions, 4);
    end

    if ~isempty(UnstableOutofTransitions)
        UnstableTransitionsOutofREM(RecordingIdx, :, :, :) = mean(UnstableOutofTransitions, 4, 'omitnan');
        Metadata.nUnstableTransitionsOutofREM(RecordingIdx) = size(UnstableOutofTransitions, 4);
    end

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheName), 'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StableTransitionsOutofREM', 'UnstableTransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'WindowSeconds', 'TargetEpochLength')


function BandPower = compute_custom_band_power(PeriodicPower, FrequenciesPeriodic, Metadata, RecordingIdx, Bands, BandLabels, Channels, Chanlocs)

nBands = numel(BandLabels);
nChannels = size(PeriodicPower, 1);
nEpochs = size(PeriodicPower, 2);

BandPower = nan(nChannels, nEpochs, nBands);

for BandIdx = 1:nBands
    Range = get_rem_custom_range(Metadata, RecordingIdx, BandLabels{BandIdx}, Bands.(BandLabels{BandIdx}));
    RangeIdx = dsearchn(FrequenciesPeriodic', Range(:));
    RangeIdx = sort(RangeIdx);
    BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
    BandPower(BandChannels, :, BandIdx) = mean(PeriodicPower(BandChannels, :, RangeIdx(1):RangeIdx(2)), 3, 'omitnan');
end
end


function Range = get_rem_custom_range(Metadata, RecordingIdx, BandLabel, FallbackRange)

Frequency = Metadata.(['R_PeakFrequency_', BandLabel])(RecordingIdx);
Bandwidth = Metadata.(['R_PeakBandwidth_', BandLabel])(RecordingIdx);

if isnan(Frequency) || isnan(Bandwidth) || Bandwidth<=0
    Range = FallbackRange;
else
    Range = sort(Frequency + [-Bandwidth, Bandwidth]);
end
end


function Transition = extract_transition(BandPower, TransitionEpoch, EpochLength, TransitionTime, IsIntoREM)

nChannels = size(BandPower, 1);
nTime = numel(TransitionTime);
nBands = size(BandPower, 3);
nEpochs = size(BandPower, 2);

Transition = nan(nChannels, nTime, nBands);

for TimeIdx = 1:nTime
    if IsIntoREM
        EpochIdx = floor(TransitionTime(TimeIdx)/EpochLength) + TransitionEpoch;
    else
        EpochIdx = floor(TransitionTime(TimeIdx)/EpochLength) + TransitionEpoch + 1;
    end

    if EpochIdx<1 || EpochIdx>nEpochs
        continue
    end

    Transition(:, TimeIdx, :) = BandPower(:, EpochIdx, :);
end
end
