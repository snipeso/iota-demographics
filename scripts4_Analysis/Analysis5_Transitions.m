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
TransitionTime = ((-FlankWindowMinutes*60 + NewEpochLength/2):NewEpochLength:(FlankWindowMinutes*60 - NewEpochLength/2)) / 60; % minutes
MinBoutEpochs = ceil(MinBoutMinutes*60/NewEpochLength);
nFlankWindowEpochs = ceil(FlankWindowMinutes*60/NewEpochLength);
UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/NewEpochLength);

%%% load in metadata
load(fullfile(CacheDir, CacheMetadata), 'Metadata', 'ScoringLabels', 'ScoringIndexes')

[Metadata, UniqueMetadata] = adjust_metadata(Metadata, false);
Metadata.nREMBouts = zeros(height(Metadata), 1);

nParticipants = size(UniqueMetadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);

CoreChannels = struct();
for BandIdx = 1:nBands
    CoreChannels.(BandLabels{BandIdx}) = Channels.coreEEG;
end
REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

UniqueMetadata.Exists = false(nParticipants, 1);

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



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for ParticipantIdx = 1:nParticipants

    RecordingIndexes = Metadata.RecordingIndex(strcmp(Metadata.Participant, UniqueMetadata.Participant{ParticipantIdx})); % gets all the sessions for this participant

    ParticipantIntoTransitions = nan(0, nBands, nTime);
    ParticipantOutofTransitions = nan(0, nBands, nTime);
    ParticipantIntoStages = nan(0, nFlankWindowEpochs, nStages);
    ParticipantOutofStages = nan(0, nFlankWindowEpochs, nStages);

    for RecordingIdx = RecordingIndexes'

        [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
        if ~exist(Filepath, 'file'); continue; end

        load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs', 'Time')
        if isempty(PeriodicPower); continue; end

        EpochLength = Parameters.EpochLengths.(Dataset);
        UpsampleFactor = EpochLength/NewEpochLength;

        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        %%% compute band power and z-score
        BandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, Chanlocs, Bands, CoreChannels);
        BandPower = zscore_power(BandPower);

        %%% upsample to TargetEpochLength resolution
        BandPower = repelem(BandPower, 1, UpsampleFactor);
        Scoring = repelem(Scoring(:)', UpsampleFactor);
        TotEpochs = numel(Scoring);

        %%% find all stable REM bouts
        isREM = Scoring == REMStageIdx;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;
        Starts = Starts(Durations >= MinBoutEpochs);
        Ends = Ends(Durations >= MinBoutEpochs);
        if isempty(Starts); continue; end

        Metadata.nREMBouts(RecordingIdx) = numel(Starts);

        %%% extract transitions
        [IntoTransitions, IntoStages, IntoPreWindowREMPercent, IntoBoutIndexes, ...
         OutofTransitions, OutofStages, OutofPostWindowREMPercent, OutofBoutIndexes] = ...
            extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, ...
            TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs);

        %%% clean bouts (0% prior/subsequent REM) for participant average
        ParticipantIntoTransitions  = cat(1, ParticipantIntoTransitions,  IntoTransitions(IntoPreWindowREMPercent == 0, :, :));
        ParticipantIntoStages       = cat(1, ParticipantIntoStages,       IntoStages(IntoPreWindowREMPercent == 0, :, :));
        ParticipantOutofTransitions = cat(1, ParticipantOutofTransitions, OutofTransitions(OutofPostWindowREMPercent == 0, :, :));
        ParticipantOutofStages      = cat(1, ParticipantOutofStages,      OutofStages(OutofPostWindowREMPercent == 0, :, :));

        %%% all valid bouts for by-bout analysis
        nNewInto = size(IntoTransitions, 1);
        IntoBoutMeta = repmat(Metadata(RecordingIdx, :), nNewInto, 1);
        IntoBoutMeta.BoutIdx             = IntoBoutIndexes;
        IntoBoutMeta.PreWindowREMPercent = IntoPreWindowREMPercent;

        nNewOutof = size(OutofTransitions, 1);
        OutofBoutMeta = repmat(Metadata(RecordingIdx, :), nNewOutof, 1);
        OutofBoutMeta.BoutIdx              = OutofBoutIndexes;
        OutofBoutMeta.PostWindowREMPercent = OutofPostWindowREMPercent;

        IntoREMTransitionsByBout   = cat(1, IntoREMTransitionsByBout,   IntoTransitions);
        IntoREMStagesByBout        = cat(1, IntoREMStagesByBout,         IntoStages);
        IntoREMTransitionMetadata  = cat(1, IntoREMTransitionMetadata,   IntoBoutMeta);
        OutofREMTransitionsByBout  = cat(1, OutofREMTransitionsByBout,   OutofTransitions);
        OutofREMStagesByBout       = cat(1, OutofREMStagesByBout,        OutofStages);
        OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata,  OutofBoutMeta);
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
    UniqueMetadata.Exists(ParticipantIdx) = ~isempty(ParticipantIntoTransitions) || ~isempty(ParticipantOutofTransitions);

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
    'ScoringLabels', 'ScoringIndexes', 'NewEpochLength')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Power = zscore_power(Power)
Mean = mean(Power, 2, 'omitnan');
STD = std(Power, 0, 2, 'omitnan');
Power = (Power - Mean) ./ STD;
end


function [IntoTransitions, IntoStages, IntoPreWindowREMPercent, IntoBoutIndexes, ...
    OutofTransitions, OutofStages, OutofPostWindowREMPercent, OutofBoutIndexes] = ...
    extract_rem_transitions(BandPower, Scoring, isREM, ScoringIndexes, Starts, Ends, ...
    TotEpochs, nFlankWindowEpochs, MaxNanFraction, UnstableWindowEpochs)

nBands  = size(BandPower, 1);
nTime   = 2 * nFlankWindowEpochs;
nStages = numel(ScoringIndexes);

IntoTransitions           = nan(0, nBands, nTime);
IntoStages                = nan(0, nFlankWindowEpochs, nStages);
IntoPreWindowREMPercent   = zeros(0, 1);
IntoBoutIndexes           = zeros(0, 1);
OutofTransitions          = nan(0, nBands, nTime);
OutofStages               = nan(0, nFlankWindowEpochs, nStages);
OutofPostWindowREMPercent = zeros(0, 1);
OutofBoutIndexes          = zeros(0, 1);

for BoutIdx = 1:numel(Starts)
    Start = Starts(BoutIdx);
    End   = Ends(BoutIdx);

    if Start > UnstableWindowEpochs
        IntoTransition = BandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
        TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
        IntoTransition(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            IntoTransitions = cat(1, IntoTransitions, permute(IntoTransition, [3, 1, 2]));
            IntoStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, Start, nFlankWindowEpochs, 'before');
            IntoStages = cat(1, IntoStages, permute(IntoStageMatrix, [3, 1, 2]));
            IntoPreWindowREMPercent(end+1, 1) = 100 * mean(isREM(Start-UnstableWindowEpochs:Start-1));
            IntoBoutIndexes(end+1, 1)         = BoutIdx;
        end
    end

    if End <= TotEpochs - UnstableWindowEpochs
        OutofTransition = BandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);
        TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
        OutofTransition(TooManyNans, :) = nan;
        if ~all(TooManyNans)
            OutofTransitions = cat(1, OutofTransitions, permute(OutofTransition, [3, 1, 2]));
            OutofStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
            OutofStages = cat(1, OutofStages, permute(OutofStageMatrix, [3, 1, 2]));
            OutofPostWindowREMPercent(end+1, 1) = 100 * mean(isREM(End+1:End+UnstableWindowEpochs));
            OutofBoutIndexes(end+1, 1)          = BoutIdx;
        end
    end
end
end
