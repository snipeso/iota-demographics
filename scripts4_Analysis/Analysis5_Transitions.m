% Gathers custom-band periodic power around transitions into and out of REM.
% Power is z-scored within each session before concatenating bouts. Bouts are
% averaged per participant before saving in the main transition arrays. Also
% saves all individual out-of-REM bouts with metadata (for split analyses).
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat (for custom bands)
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
FlankWindowMinutes = 5;          % minutes of data on each side of transition
UnstableWindowMinutes = 10;  % after transition, how much REM is in this window?
MaxNanFraction = 1/3;
NewEpochLength = 10;   % seconds; scoring is upsampled to this resolution to handle different epochs lengths of NIN and KISPI

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheMetadata = 'AllStagePeaksByBand.mat';
CacheTransitions = 'Transitions.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

%%% derived window sizes
nTime = 2*FlankWindowMinutes*60/NewEpochLength;
TransitionTime = (-FlankWindowMinutes*60 + NewEpochLength/2):NewEpochLength:(FlankWindowMinutes*60 - NewEpochLength/2); %CLAUDETODO: make transition time in minutes, so in the later scripts there's no need to calculate it 
MinBoutEpochs = ceil(MinBoutMinutes*60/NewEpochLength);
nFlankWindowEpochs = ceil(FlankWindowMinutes*60/NewEpochLength);
UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/NewEpochLength);

%%% load in metadata
load(fullfile(CacheDir, CacheMetadata), 'Metadata', 'ScoringLabels', 'ScoringIndexes')

[Metadata, UniqueMetadata] = adjust_metadata(Metadata);

nParticipants = size(UniqueMetadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);
REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

UniqueMetadata.Exists = false(nParticipants, 1);

TransitionsIntoREM = nan(nParticipants, nBands, nTime);
TransitionsOutofREM = nan(nParticipants, nBands, nTime);
StagesIntoREM = nan(nParticipants, nFlankWindowEpochs, nStages); % keep track of which stages were before and after REM
StagesOutofREM = nan(nParticipants, nFlankWindowEpochs, nStages);

StandardBandTransitionsIntoREM = nan(nParticipants, nBands, nTime); % using conventional bands, just for when no peak was detected in REM, e.g. for sigma
StandardBandTransitionsOutofREM = nan(nParticipants, nBands, nTime);

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);
OutofREMTransitionMetadata = table();
StandardBandOutofREMByBout = nan(0, nBands, nTime);
% CLAUDETODO: do the by bout data collection also for transitions into REM



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for ParticipantIdx = 1:nParticipants

    RecordingIndexes = Metadata.RecordingIndex(strcmp(Metadata.Participant, UniqueMetadata.Participant{ParticipantIdx})); % gets all the sessions for this participant

    ParticipantIntoTransitions = nan(0, nBands, nTime);
    ParticipantOutofTransitions = nan(0, nBands, nTime);
    ParticipantIntoStages = nan(0, nFlankWindowEpochs, nStages);
    ParticipantOutofStages = nan(0, nFlankWindowEpochs, nStages);
    ParticipantIntoStandardTransitions = nan(0, nBands, nTime);
    ParticipantOutofStandardTransitions = nan(0, nBands, nTime);

    for RecordingIdx = RecordingIndexes'

        [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
        if ~exist(Filepath, 'file'); continue; end

        load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs', 'Time')
        if isempty(PeriodicPower); continue; end

        EpochLength = Parameters.EpochLengths.(Dataset);
        UpsampleFactor = EpochLength/NewEpochLength;

        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        %%% compute band power and z-score
        CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);
        CustomBandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, Chanlocs, CustomBands(REMStageIdx), Channels); % CLAUDETODO: instead of using channels, use the Top10ChannelsREMBands like in Analysis3
        CustomBandPower = zscore_power(CustomBandPower);

        StandardBandPower = core_band_timecourses(PeriodicPower, FrequenciesPeriodic, Chanlocs, Bands, Channels.coreEEG); % CLAUDETODO: switch to using the same band_timecourses function, but use Channels.coreEEG for all of them instead of custom channels
        StandardBandPower = zscore_power(StandardBandPower);

        %%% upsample to TargetEpochLength resolution
        CustomBandPower = repelem(CustomBandPower, 1, UpsampleFactor);
        StandardBandPower = repelem(StandardBandPower, 1, UpsampleFactor);
        Scoring = repelem(Scoring(:)', UpsampleFactor);
        TotEpochs = numel(Scoring);

        %%% find all stable REM bouts
        isREM = Scoring == REMStageIdx;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;
        Starts = Starts(Durations >= MinBoutEpochs);
        Ends = Ends(Durations >= MinBoutEpochs);
        if isempty(Starts); continue; end

        %%% extract transitions for each band type
        [IntoCustom, IntoStages, OutofCustom, OutofStages, OutofCustomByBout, OutofStagesByBout, BoutMeta] = ...
            extract_rem_transitions(CustomBandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, ...
            TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs, Metadata, RecordingIdx);

        [IntoStandard, ~, OutofStandard, ~, OutofStandardByBout] = ...
            extract_rem_transitions(StandardBandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, ...
            TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs, Metadata, RecordingIdx);

        %%% accumulate within participant
        ParticipantIntoTransitions = cat(1, ParticipantIntoTransitions, IntoCustom);
        ParticipantIntoStages = cat(1, ParticipantIntoStages, IntoStages);
        ParticipantOutofTransitions = cat(1, ParticipantOutofTransitions, OutofCustom);
        ParticipantOutofStages = cat(1, ParticipantOutofStages, OutofStages);
        ParticipantIntoStandardTransitions = cat(1, ParticipantIntoStandardTransitions, IntoStandard);
        ParticipantOutofStandardTransitions = cat(1, ParticipantOutofStandardTransitions, OutofStandard);

        OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, OutofCustomByBout);
        OutofREMStagesByBout = cat(1, OutofREMStagesByBout, OutofStagesByBout);
        OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata, BoutMeta);
        StandardBandOutofREMByBout = cat(1, StandardBandOutofREMByBout, OutofStandardByBout);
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
    if ~isempty(ParticipantIntoStandardTransitions)
        StandardBandTransitionsIntoREM(ParticipantIdx, :, :) = mean(ParticipantIntoStandardTransitions, 1, 'omitnan');
    end
    if ~isempty(ParticipantOutofStandardTransitions)
        StandardBandTransitionsOutofREM(ParticipantIdx, :, :) = mean(ParticipantOutofStandardTransitions, 1, 'omitnan');
    end

    UniqueMetadata.Exists(ParticipantIdx) = ~isempty(ParticipantIntoTransitions) || ~isempty(ParticipantOutofTransitions);

    disp(['Finished ', num2str(ParticipantIdx), '/', num2str(nParticipants)])
end

save(fullfile(CacheDir, CacheTransitions), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'StandardBandTransitionsIntoREM', 'StandardBandTransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', 'StandardBandOutofREMByBout', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'UniqueMetadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'NewEpochLength')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Power = zscore_power(Power)
Mean = mean(Power, 2, 'omitnan');
STD = std(Power, 0, 2, 'omitnan');
Power = (Power - Mean) ./ STD;
end


function AverageBandPower = core_band_timecourses(PeriodicPower, FrequenciesPeriodic, Chanlocs, Bands, CoreChannels)
% Like band_timecourses, but uses one channel set for all bands.
BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);
BandPower = oscip.average.power_bands(PeriodicPower, Bands, FrequenciesPeriodic);
CoreIdxs = labels2indexes(CoreChannels, Chanlocs);
AverageBandPower = nan(nBands, size(BandPower, 2));
for BandIdx = 1:nBands
    AverageBandPower(BandIdx, :) = mean(BandPower(CoreIdxs, :, BandIdx), 1, 'omitnan');
end
end


function [IntoTransitions, IntoStages, OutofTransitions, OutofStages, OutofBoutTransitions, OutofBoutStages, BoutMetadata] = ...
    extract_rem_transitions(AverageBandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, ...
    TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs, Metadata, RecordingIdx)

nBands = size(AverageBandPower, 1);
nTime = 2 * nFlankWindowEpochs;
nStages = numel(ScoringIndexes);

IntoTransitions     = nan(0, nBands, nTime);
IntoStages          = nan(0, nFlankWindowEpochs, nStages);
OutofTransitions    = nan(0, nBands, nTime);
OutofStages         = nan(0, nFlankWindowEpochs, nStages);
OutofBoutTransitions = nan(0, nBands, nTime);
OutofBoutStages     = nan(0, nFlankWindowEpochs, nStages);
BoutMetadata        = table();

for BoutIdx = 1:numel(Starts)
    Start = Starts(BoutIdx);
    End = Ends(BoutIdx);

    %%% into-REM transition
    if Start > nFlankWindowEpochs
        IntoTransition = AverageBandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
        TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
        IntoTransition(TooManyNans, :) = nan;

        if ~any(isREM(Start-nFlankWindowEpochs:Start-1))
            IntoTransitions = cat(1, IntoTransitions, reshape(IntoTransition, 1, nBands, nTime));
            IntoStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, Start, nFlankWindowEpochs, 'before');
            IntoStages = cat(1, IntoStages, reshape(IntoStageMatrix, 1, nFlankWindowEpochs, nStages)); % CLAUDETODO: here and everywhere, instead of using reshape, use permute, like permute(IntoStageMatrix, [3, 1, 2]) or however it makes sense
         end
    end

    %%% out-of-REM transition
    if End <= TotEpochs - nFlankWindowEpochs
        OutofTransition = AverageBandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);
        TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
        OutofTransition(TooManyNans, :) = nan;

        %%% clean transitions only (no REM return): for participant-averaged analysis
        if ~any(isREM(End+1:End+nFlankWindowEpochs))
            OutofTransitions = cat(1, OutofTransitions, reshape(OutofTransition, 1, nBands, nTime));
            OutofStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
            OutofStages = cat(1, OutofStages, reshape(OutofStageMatrix, 1, nFlankWindowEpochs, nStages));
        end

        %%% all qualifying bouts: for by-bout split analysis — paired one-to-one with BoutMetadata
        if End <= TotEpochs - UnstableWindowEpochs
            PostWindowScores = isREM(End+1:End+UnstableWindowEpochs);
            OutofBoutTransitions = cat(1, OutofBoutTransitions, reshape(OutofTransition, 1, nBands, nTime));
            OutofBoutStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
            OutofBoutStages = cat(1, OutofBoutStages, reshape(OutofBoutStageMatrix, 1, nFlankWindowEpochs, nStages));
            Row = Metadata(RecordingIdx, :);
            Row.BoutIdx = BoutIdx;
            Row.PostWindowREMPercent = 100*mean(PostWindowScores);
            BoutMetadata = cat(1, BoutMetadata, Row);
        end
    end
end
end
