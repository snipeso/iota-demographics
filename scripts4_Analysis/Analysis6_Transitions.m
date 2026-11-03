% Gathers band power around transitions into and out of REM using standard bands.
% Power is z-scored within each session before concatenating bouts. Bouts are
% averaged per participant before saving in the main transition arrays. Also
% saves all individual out-of-REM bouts with metadata (for split analyses).
% Finally fits sigmoids to the participant-averaged transitions (moved here
% from Analysis7) so all transition processing and outputs live in one place.
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat
% Outputs: Transitions.mat (transitions, stages, by-bout data, and sigmoids)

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
WindowMinutes = 5; % minimum bout length, flank window on each side of a transition, and window for checking nearby REM
MaxNanFraction = 1/3;
NewEpochLength = 5;   % seconds; scoring is upsampled to this resolution to handle different epochs lengths of NIN and KISPI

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
TransitionTime = (-WindowMinutes*60:NewEpochLength:WindowMinutes*60);
TransitionTime = (TransitionTime(1:end-1) + NewEpochLength/2)./60; % each time point is the midpoint of the epoch, in minutes
nTime = numel(TransitionTime);
WindowEpochs = ceil(WindowMinutes*60/NewEpochLength);

%%% load in metadata
load(fullfile(CacheDir, CacheMetadata), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Top10ChannelsREMBands')

[Metadata, MetadataUnique] = adjust_metadata(Metadata); % this metadata has the columns ParticipantOriginal so it can still find the right file
Metadata.nREMBouts = zeros(height(Metadata), 1);

nParticipants = size(MetadataUnique, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);

CoreChannels = struct();
for BandIdx = 1:nBands
    CoreChannels.(BandLabels{BandIdx}) = Channels.coreEEG;
end


% set up blanks
TransitionsIntoREM = nan(nParticipants, nBands, nTime);
TransitionsOutofREM = nan(nParticipants, nBands, nTime);
StagesIntoREM = nan(nParticipants, WindowEpochs, nStages);
StagesOutofREM = nan(nParticipants, WindowEpochs, nStages);

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, WindowEpochs, nStages);
OutofREMTransitionMetadata = table();
IntoREMTransitionsByBout = nan(0, nBands, nTime);
IntoREMStagesByBout = nan(0, WindowEpochs, nStages);
IntoREMTransitionMetadata = table();

REMQuantiles = nan(0, nBands, nQuantiles);
REMQuantilesMetadata = table();

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for ParticipantIdx = 1:nParticipants

    % get all rows for a given participant
    RecordingIndexes = find(strcmp(Metadata.Participant, MetadataUnique.Participant{ParticipantIdx})); % gets all the sessions for this participant

    % set up blanks just to gather all participant info
    ParticipantIntoTransitions = nan(0, nBands, nTime);
    ParticipantOutofTransitions = nan(0, nBands, nTime);
    ParticipantIntoStages = nan(0, WindowEpochs, nStages);
    ParticipantOutofStages = nan(0, WindowEpochs, nStages);

    for RecordingIdx = RecordingIndexes'

        %%% load in data
        [Filepath, Dataset] = filepath_from_metadata(SourcePowerPath, Metadata, RecordingIdx);

        load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs', 'Time')

        EpochLength = Parameters.EpochLengths.(Dataset);

        %%% clean, average and smooth data
        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        BandPower = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, ...
            Metadata(RecordingIdx, :), squeeze(Top10ChannelsREMBands(Metadata.RecordingIndex(RecordingIdx), :, :)), BandLabels, Chanlocs)'; % temp: switching dimensions because rest of code went one way, and need to slowly disentangle it

        SmoothEpochs = SmoothWindow * 60 / EpochLength;
        BandPower = smooth_bands(BandPower, SmoothEpochs);

        % upsample to TargetEpochLength resolution
        UpsampleFactor = EpochLength/NewEpochLength;

        BandPower = upsample_linear(BandPower, UpsampleFactor);
        Scoring = repelem(Scoring, UpsampleFactor);
        TotEpochs = numel(Scoring);

        %%% Cut out transitions

        % find all stable REM bouts
        isREM = Scoring == REMScore;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;
        Starts = Starts(Durations >= WindowEpochs);
        Ends = Ends(Durations >= WindowEpochs);
        Durations  = Durations(Durations >= WindowEpochs);
        Durations  = Durations(:);

        Metadata.nREMBouts(RecordingIdx) = numel(Starts);

        % extract transitions
        [IntoTransitions, IntoStages, IntoPreWindowREMPercent, ...
            OutofTransitions, OutofStages, OutofPostWindowREMPercent, ...
            NormalizedREM, REMDurations] = ...
            extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, Durations, ...
            TotEpochs, WindowEpochs, MaxNanFraction, nQuantiles);

        %%% clean bouts (0% prior/subsequent REM) for participant average; all bouts are already >= WindowEpochs long
        IntoKeep  = IntoPreWindowREMPercent   == 0;
        OutofKeep = OutofPostWindowREMPercent == 0;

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


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameterize transitions with sigmoids (moved here from Analysis7)
% Fit sigmoids to the smoothed participant-averaged transitions, so all the
% transition processing happens together and everything lands in one cache
% file. Onset/offset times are used in Figure 5 and Figure 6.
% Sigmoid column 6 stores CorrectDirection (1 correct, 0 incorrect, NaN when
% no usable fit exists). Columns 1:5 and Models still exclude wrong directions.

RMSEThreshold = 1; % decided late not to actually use this, so set to harmless 1
SigmaIdx = find(strcmp(BandLabels, 'Sigma'), 1);

%%% Beta and Iota increase into REM, decrease out of REM
[SigmoidsIntoREM,  ModelsIntoREM]  = parameterize_transitions(TransitionsIntoREM, TransitionsIntoREM, TransitionTime, RMSEThreshold, 'increase');
[SigmoidsOutofREM, ModelsOutofREM] = parameterize_transitions(TransitionsOutofREM, TransitionsOutofREM, TransitionTime, RMSEThreshold, 'decrease');

%%% Sigma is NREM-specific: decreases into REM, increases out of REM
[SigmoidsIntoREM(:, SigmaIdx, :),  ModelsIntoREM(:, SigmaIdx, :)]  = parameterize_transitions(TransitionsIntoREM( :, SigmaIdx, :), TransitionsIntoREM( :, SigmaIdx, :), TransitionTime, RMSEThreshold, 'decrease');
[SigmoidsOutofREM(:, SigmaIdx, :), ModelsOutofREM(:, SigmaIdx, :)] = parameterize_transitions(TransitionsOutofREM(:, SigmaIdx, :), TransitionsOutofREM(:, SigmaIdx, :), TransitionTime, RMSEThreshold, 'increase');


save(fullfile(CacheDir, CacheTransitions), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'IntoREMTransitionsByBout', 'IntoREMTransitionMetadata', ...
    'IntoREMStagesByBout', ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'ModelsIntoREM', 'ModelsOutofREM', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'MetadataUnique', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'NewEpochLength', 'REMQuantiles', 'REMQuantilesMetadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [IntoTransitions, IntoStages, IntoPreWindowREMPercent, ...
    OutofTransitions, OutofStages, OutofPostWindowREMPercent, ...
    NormalizedTimeREM, REMDurations] = ...
    extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, Durations, ...
    TotEpochs, WindowEpochs, MaxNanFraction, nQuantiles)

nBands  = size(BandPower, 1);
nTime   = 2 * WindowEpochs;

% set up blanks
IntoWindows   = nan(0, nBands, nTime);
IntoValidStarts  = zeros(0, 1);
OutofWindows  = nan(0, nBands, nTime);
OutofValidEnds   = zeros(0, 1);
NormalizedTimeREM = nan(0, nBands, nQuantiles);
REMDurations = zeros(0, 1);

% loop through all REM bouts
for BoutIdx = 1:numel(Starts)
    Start = Starts(BoutIdx);
    End   = Ends(BoutIdx);

    if Start > WindowEpochs && Start + WindowEpochs - 1 <= TotEpochs % make sure not on edge
        Snippet = BandPower(:, Start-WindowEpochs:Start+WindowEpochs-1);
        TooManyNans = mean(isnan(Snippet), 2) > MaxNanFraction;
        Snippet(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            IntoWindows  = cat(1, IntoWindows,  permute(Snippet, [3, 1, 2]));
            IntoValidStarts(end+1, 1) = Start;
        end
    end

    if End <= TotEpochs - WindowEpochs && End - WindowEpochs + 1 >= 1
        Snippet = BandPower(:, End-WindowEpochs+1:End+WindowEpochs);
        TooManyNans = mean(isnan(Snippet), 2) > MaxNanFraction;
        Snippet(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            OutofWindows  = cat(1, OutofWindows,  permute(Snippet, [3, 1, 2]));
            OutofValidEnds(end+1, 1)  = End;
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

%%% collect stages and REM percentages
[IntoStages, IntoPreWindowREMPercent] = collect_stages_and_rem_percent( ...
    Scoring, isREM, ScoringIndexes, IntoValidStarts, WindowEpochs, 'before');
[OutofStages, OutofPostWindowREMPercent] = collect_stages_and_rem_percent( ...
    Scoring, isREM, ScoringIndexes, OutofValidEnds, WindowEpochs, 'after');
end


function [Stages, WindowREMPercent] = collect_stages_and_rem_percent( ...
    Scoring, isREM, ScoringIndexes, Points, WindowEpochs, Direction)
% Tally sleep stages in the flank window and the percent of REM in the
% WindowEpochs adjacent to each transition point. Direction 'before' looks
% back from each point (into-REM), 'after' looks forward (out-of-REM).
nBouts  = numel(Points);
nStages = numel(ScoringIndexes);
Stages           = nan(nBouts, WindowEpochs, nStages);
WindowREMPercent = zeros(nBouts, 1);

for BoutIdx = 1:nBouts
    Point = Points(BoutIdx);
    Stages(BoutIdx, :, :) = stage_matrix_from_point(Scoring, ScoringIndexes, Point, WindowEpochs, Direction);
    switch Direction
        case 'before'
            WindowREMPercent(BoutIdx) = 100 * mean(isREM(Point-WindowEpochs:Point-1));
        case 'after'
            WindowREMPercent(BoutIdx) = 100 * mean(isREM(Point+1:Point+WindowEpochs));
    end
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

BandPower = fillmissing(BandPower, 'linear', 2, 'MaxGap', SmoothEpochs*2);
end

function ResampledMatrix = upsample_linear(Matrix, UpsampleFactor)
% Linear upsampling along columns.

n  = size(Matrix,2);
x  = 1:n;
xq = linspace(1,n,n*UpsampleFactor);

ResampledMatrix = interp1(x, Matrix.', xq, 'linear').';
end
