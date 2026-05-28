% Gathers band power around transitions into and out of REM using standard bands.
% Power is z-scored within each session before concatenating bouts. Bouts are
% averaged per participant before saving in the main transition arrays. Also
% saves all individual out-of-REM bouts with metadata (for split analyses).
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat
% Outputs: Transitions.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Channels = Parameters.Channels;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);

%%% window / bout parameters
MinBoutMinutes = 5;
LongBoutMinutes = 5; % minimum REM duration for participant-average transitions
FlankWindowMinutes = 5; % minutes of data on each side of transition
UnstableWindowMinutes = 5;  % after transition, how much REM is in this window?
MaxNanFraction = 1/3;
NewEpochLength = 5;   % seconds; scoring is upsampled to this resolution to handle different epochs lengths of NIN and KISPI
% CLAUDETODO: since these are all the same value, simplify the code so it
% only takes one variable: WindowMinutes = 5; and see if any parts of the
% code can be removed,i.e. if something already met the condition of being
% 5 min long, no need to happen again.

SmoothWindow = 1; % smooth data by this many minutes
nQuantiles = 10;

%%% cache
SourcePowerPath = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheMetadata = 'AllStagePeaksByBand.mat';
CacheTransitions = 'Transitions.mat';

REMScore = 1;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

%%% derived window sizes
TransitionTime = (-FlankWindowMinutes*60:NewEpochLength:FlankWindowMinutes*60);
TransitionTime = (TransitionTime(1:end-1) + NewEpochLength/2)./60; % each time point is the midpoint of the epoch, in minutes
nTime = numel(TransitionTime);
MinBoutEpochs = ceil(MinBoutMinutes*60/NewEpochLength);
MinLongBoutEpochs = ceil(LongBoutMinutes*60/NewEpochLength);
nFlankWindowEpochs = ceil(FlankWindowMinutes*60/NewEpochLength);
nUnstableWindowEpochs = ceil(UnstableWindowMinutes*60/NewEpochLength);

%%% load in metadata
load(fullfile(CacheDir, CacheMetadata), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Top10ChannelsREMBands')

[Metadata, UniqueMetadata] = adjust_metadata(Metadata, false); % this metadata has the columns ParticipantOriginal so it can still find the right file
Metadata.nREMBouts = zeros(height(Metadata), 1);

nParticipants = size(UniqueMetadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);

CoreChannels = struct();
for BandIdx = 1:nBands
    CoreChannels.(BandLabels{BandIdx}) = Channels.coreEEG;
end


% set up blanks
TransitionsIntoREM = nan(nParticipants, nBands, nTime);
TransitionsOutofREM = nan(nParticipants, nBands, nTime);
StagesIntoREM = nan(nParticipants, nFlankWindowEpochs, nStages);
StagesOutofREM = nan(nParticipants, nFlankWindowEpochs, nStages);

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);
OutofREMTransitionMetadata = table();
IntoREMTransitionsByBout = nan(0, nBands, nTime);
IntoREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);
IntoREMTransitionMetadata = table();

REMQuantiles = nan(0, nBands, nQuantiles);
REMQuantilesMetadata = table();

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for ParticipantIdx = 1:nParticipants

    % get all rows for a given participant
    RecordingIndexes = find(strcmp(Metadata.Participant, UniqueMetadata.Participant{ParticipantIdx})); % gets all the sessions for this participant

    % set up blanks just to gather all participant info
    ParticipantIntoTransitions = nan(0, nBands, nTime);
    ParticipantOutofTransitions = nan(0, nBands, nTime);
    ParticipantIntoStages = nan(0, nFlankWindowEpochs, nStages);
    ParticipantOutofStages = nan(0, nFlankWindowEpochs, nStages);

    for RecordingIdx = RecordingIndexes'

        %%% load in data
        [Filepath, Dataset] = filepath_from_metadata(SourcePowerPath, Metadata, RecordingIdx);

        load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs', 'Time')

        EpochLength = Parameters.EpochLengths.(Dataset);

        %%% clean, average and smooth data
        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        BandPower = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, ...
            Metadata(RecordingIdx, :), squeeze(Top10ChannelsREMBands(RecordingIdx, :, :)), BandLabels, Chanlocs)'; % temp: switching dimensions because rest of code went one way, and need to slowly disentangle it

        SmoothEpochs = SmoothWindow * EpochLength;
        BandPower = smooth_bands(BandPower, SmoothEpochs);

        % upsample to TargetEpochLength resolution
        UpsampleFactor = EpochLength/NewEpochLength;

        BandPower = repelem(BandPower, 1, UpsampleFactor);
        Scoring = repelem(Scoring(:)', UpsampleFactor);
        TotEpochs = numel(Scoring);

        %%% Cut out transitions

        % find all stable REM bouts
        isREM = Scoring == REMScore;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;
        Starts = Starts(Durations >= MinBoutEpochs);
        Ends = Ends(Durations >= MinBoutEpochs);
        Durations  = Durations(Durations >= MinBoutEpochs);
        Durations  = Durations(:);

        Metadata.nREMBouts(RecordingIdx) = numel(Starts);

        % extract transitions
        [IntoTransitions, IntoStages, IntoPreWindowREMPercent, IntoDurations, ...
            OutofTransitions, OutofStages, OutofPostWindowREMPercent, OutofDurations, ...
            NormalizedREM, REMDurations] = ...
            extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, Durations, ...
            TotEpochs, nFlankWindowEpochs, MaxNanFraction, nUnstableWindowEpochs, nQuantiles);

        %%% clean bouts (0% prior/subsequent REM, >= LongBoutMinutes REM) for participant average
        IntoKeep  = IntoPreWindowREMPercent   == 0 & IntoDurations  >= MinLongBoutEpochs;
        OutofKeep = OutofPostWindowREMPercent == 0 & OutofDurations >= MinLongBoutEpochs;

        ParticipantIntoTransitions  = cat(1, ParticipantIntoTransitions,  IntoTransitions(IntoKeep, :, :));
        ParticipantIntoStages       = cat(1, ParticipantIntoStages,       IntoStages(IntoKeep, :, :));
        ParticipantOutofTransitions = cat(1, ParticipantOutofTransitions, OutofTransitions(OutofKeep, :, :));
        ParticipantOutofStages      = cat(1, ParticipantOutofStages,      OutofStages(OutofKeep, :, :));

        %%% all valid bouts for by-bout analysis
        nNewInto = size(IntoTransitions, 1);
        IntoBoutMeta = repmat(Metadata(RecordingIdx, :), nNewInto, 1);
        IntoBoutMeta.PreWindowREMPercent = IntoPreWindowREMPercent;

        nNewOutof = size(OutofTransitions, 1);
        OutofBoutMetadata = repmat(Metadata(RecordingIdx, :), nNewOutof, 1);
        OutofBoutMetadata.PostWindowREMPercent = OutofPostWindowREMPercent;

        nBouts = size(NormalizedREM, 1);
        REMMetadata = repmat(Metadata(RecordingIdx, :), nBouts, 1);
        REMMetadata.REMDur = REMDurations*NewEpochLength/60;

        IntoREMTransitionsByBout   = cat(1, IntoREMTransitionsByBout,   IntoTransitions);
        IntoREMStagesByBout        = cat(1, IntoREMStagesByBout,         IntoStages);
        IntoREMTransitionMetadata  = cat(1, IntoREMTransitionMetadata,   IntoBoutMeta);
        OutofREMTransitionsByBout  = cat(1, OutofREMTransitionsByBout,   OutofTransitions);
        OutofREMStagesByBout       = cat(1, OutofREMStagesByBout,        OutofStages);
        OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata,  OutofBoutMetadata);
        REMQuantiles = cat(1, REMQuantiles, NormalizedREM);
        REMQuantilesMetadata = cat(1, REMQuantilesMetadata, REMMetadata);
    end

    %%% average all bouts for this participant
    if ~isempty(ParticipantIntoTransitions)
        TransitionsIntoREM(ParticipantIdx, :, :) = mean(ParticipantIntoTransitions, 1, 'omitnan');
        StagesIntoREM(ParticipantIdx, :, :) = mean(ParticipantIntoStages, 1, 'omitnan');
    end
    if ~isempty(ParticipantOutofTransitions)
        TransitionsOutofREM(ParticipantIdx, :, :) = mean(ParticipantOutofTransitions, 1, 'omitnan');
        StagesOutofREM(ParticipantIdx, :, :) = mean(ParticipantOutofStages, 1, 'omitnan');
    end

    disp(['Finished ', num2str(ParticipantIdx), '/', num2str(nParticipants)])
end

save(fullfile(CacheDir, CacheTransitions), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'IntoREMTransitionsByBout', 'IntoREMTransitionMetadata', ...
    'IntoREMStagesByBout', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'UniqueMetadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'NewEpochLength', 'REMQuantiles', 'REMQuantilesMetadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [IntoTransitions, IntoStages, IntoPreWindowREMPercent, IntoDurations, ...
    OutofTransitions, OutofStages, OutofPostWindowREMPercent, OutofDurations, ...
    NormalizedTimeREM, REMDurations] = ...
    extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, Durations, ...
    TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs,  nQuantiles)

nBands  = size(BandPower, 1);
nTime   = 2 * nFlankWindowEpochs;
nStages = numel(ScoringIndexes);

% set up blanks
IntoWindows   = nan(0, nBands, nTime);
IntoValidStarts  = zeros(0, 1);
IntoDurations    = zeros(0, 1);
OutofWindows  = nan(0, nBands, nTime);
OutofValidEnds   = zeros(0, 1);
OutofDurations   = zeros(0, 1);
NormalizedTimeREM = nan(0, nBands, nQuantiles);
REMDurations = zeros(0, 1);

% loop through all REM bouts
for BoutIdx = 1:numel(Starts)
    Start = Starts(BoutIdx);
    End   = Ends(BoutIdx);

    if Start > UnstableWindowEpochs && Start + nFlankWindowEpochs - 1 <= TotEpochs % make sure not on edge
        Snippet = BandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
        TooManyNans = mean(isnan(Snippet), 2) > MaxNanFraction;
        Snippet(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            IntoWindows  = cat(1, IntoWindows,  permute(Snippet, [3, 1, 2]));
            IntoValidStarts(end+1, 1) = Start;
            IntoDurations(end+1, 1)   = Durations(BoutIdx);
        end
    end

    if End <= TotEpochs - UnstableWindowEpochs && End - nFlankWindowEpochs + 1 >= 1
        Snippet = BandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);
        TooManyNans = mean(isnan(Snippet), 2) > MaxNanFraction;
        Snippet(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            OutofWindows  = cat(1, OutofWindows,  permute(Snippet, [3, 1, 2]));
            OutofValidEnds(end+1, 1)  = End;
            OutofDurations(end+1, 1)  = Durations(BoutIdx);
        end
    end

    Snippet = BandPower(:, Start:End);
    TooManyNans = mean(isnan(Snippet), 2) > MaxNanFraction;
    Snippet(TooManyNans, :) = nan;
    if ~all(TooManyNans)

        % resample each row to nQuantiles points
        nPoints = size(Snippet, 2);
        resampledSnippet = interp1(1:nPoints, Snippet', linspace(1, nPoints, nQuantiles))';

        NormalizedTimeREM = cat(1, NormalizedTimeREM, permute(resampledSnippet, [3 1 2]));
        REMDurations(end+1, 1) = Durations(BoutIdx);
    end
end

%%% Z-score using pooled mean/std across all bouts for this recording
IntoTransitions  = zscore_bouts(IntoWindows);
OutofTransitions = zscore_bouts(OutofWindows);
NormalizedTimeREM = zscore_bouts(NormalizedTimeREM);

%%% collect stages and REM percentages % CLAUDETODO: make this a
%%% separate function 
nIntoBouts  = size(IntoTransitions,  1);
nOutofBouts = size(OutofTransitions, 1);

IntoStages                = nan(nIntoBouts,  nFlankWindowEpochs, nStages);
IntoPreWindowREMPercent   = zeros(nIntoBouts,  1);
OutofStages               = nan(nOutofBouts, nFlankWindowEpochs, nStages);
OutofPostWindowREMPercent = zeros(nOutofBouts, 1);

for i = 1:nIntoBouts
    Start = IntoValidStarts(i);
    IntoStages(i, :, :)       = stage_matrix_from_point(Scoring, ScoringIndexes, Start, nFlankWindowEpochs, 'before');
    IntoPreWindowREMPercent(i) = 100 * mean(isREM(Start-UnstableWindowEpochs:Start-1));
end

for i = 1:nOutofBouts
    End = OutofValidEnds(i);
    OutofStages(i, :, :)        = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
    OutofPostWindowREMPercent(i) = 100 * mean(isREM(End+1:End+UnstableWindowEpochs));
end
end


function Windows = zscore_bouts(Windows)
% Z-score each band using pooled mean/std across all bouts and timepoints
if isempty(Windows); return; end
for BandIdx = 1:size(Windows, 2)
    BandData = Windows(:, BandIdx, :);
    M = mean(BandData(:), 'omitnan');
    S = std(BandData(:), 0, 'omitnan');
    Windows(:, BandIdx, :) = (Windows(:, BandIdx, :) - M) ./ S;
end
end




function BandPower = smooth_bands(BandPower, SmoothEpochs)
Gaps = isnan(BandPower);
BandPower = smoothdata(BandPower, 2, 'movmean', SmoothEpochs);
BandPower(Gaps) = nan;

BandPower = fillmissing(BandPower, 'linear', 2, 'MaxGap', SmoothEpochs);
end