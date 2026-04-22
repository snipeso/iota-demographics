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
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

%%% window / bout parameters
MinBoutMinutes = 5;
FlankWindow = 5;          % minutes of data on each side of transition
UnstableWindowMinutes = 10;
MaxNanFraction = 1/3;
TargetEpochLength = 10;   % seconds; scoring is upsampled to this resolution

%%% derived window sizes
nTime = 2*FlankWindow*60/TargetEpochLength;
TransitionTime = (-FlankWindow*60 + TargetEpochLength/2):TargetEpochLength:(FlankWindow*60 - TargetEpochLength/2);
MinBoutEpochs = ceil(MinBoutMinutes*60/TargetEpochLength);
nFlankWindowEpochs = ceil(FlankWindow*60/TargetEpochLength);
UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/TargetEpochLength);

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheName = 'Transitions.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes')

Metadata.Indexes = transpose(1:size(Metadata, 1));
UniqueMetadata = unique_metadata(Metadata);
nParticipants = size(UniqueMetadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);
REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

UniqueMetadata.Exists = false(nParticipants, 1);

TransitionsIntoREM = nan(nParticipants, nBands, nTime);
TransitionsOutofREM = TransitionsIntoREM;
StagesIntoREM = nan(nParticipants, nFlankWindowEpochs, nStages);
StagesOutofREM = StagesIntoREM;

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);
OutofREMTransitionMetadata = table();
Chanlocs = [];


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for ParticipantIdx = 1:nParticipants

    RecordingIndexes = Metadata.Indexes(strcmp(Metadata.Participant, UniqueMetadata.Participant{ParticipantIdx}));

    % accumulators for all sessions of this participant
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
        UpsampleFactor = EpochLength/TargetEpochLength;

        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        %%% compute session band power at individual peak frequencies, then z-score
        CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);
        AverageBandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, ...
            Chanlocs, CustomBands(REMStageIdx), Channels);

        Mean = mean(AverageBandPower, 2, 'omitnan');
        STD = std(AverageBandPower, 0, 2, 'omitnan');
        AverageBandPower = (AverageBandPower - Mean) ./ STD;

        %%% upsample to TargetEpochLength resolution
        AverageBandPower = repelem(AverageBandPower, 1, UpsampleFactor);
        Scoring = repelem(Scoring(:)', UpsampleFactor);
        TotEpochs = numel(Scoring);

        %%% find all stable REM bouts
        isREM = Scoring == REMStageIdx;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;
        Starts = Starts(Durations >= MinBoutEpochs);
        Ends = Ends(Durations >= MinBoutEpochs);
        nBouts = numel(Starts);

        if nBouts == 0; continue; end

        % %suggested function: [IntoTransitions, IntoStages, OutofTransitions, OutofStages, BoutMetadata] = ...
        % %    extract_rem_transitions(AverageBandPower, Scoring, ScoringIndexes, Starts, Ends, nFlankWindowEpochs, nBands, nTime, MaxNanFraction, TotEpochs, UnstableWindowEpochs, Metadata, RecordingIdx)

        for BoutIdx = 1:nBouts
            Start = Starts(BoutIdx);
            End = Ends(BoutIdx);

            %%% into-REM transition
            if Start > nFlankWindowEpochs
                IntoTransition = AverageBandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
                TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
                IntoTransition(TooManyNans, :) = nan;

                if ~any(isREM(Start-nFlankWindowEpochs:Start-1))
                    ParticipantIntoTransitions = cat(1, ParticipantIntoTransitions, reshape(IntoTransition, 1, nBands, nTime));
                    IntoStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, Start, nFlankWindowEpochs, 'before');
                    ParticipantIntoStages = cat(1, ParticipantIntoStages, reshape(IntoStageMatrix, 1, nFlankWindowEpochs, nStages));
                end
            end

            %%% out-of-REM transition
            if End <= TotEpochs - nFlankWindowEpochs
                OutofTransition = AverageBandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);
                TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
                OutofTransition(TooManyNans, :) = nan;

                if ~any(isREM(End+1:End+nFlankWindowEpochs))
                    ParticipantOutofTransitions = cat(1, ParticipantOutofTransitions, reshape(OutofTransition, 1, nBands, nTime));
                    OutofStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
                    ParticipantOutofStages = cat(1, ParticipantOutofStages, reshape(OutofStageMatrix, 1, nFlankWindowEpochs, nStages));

                    OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, reshape(OutofTransition, 1, nBands, nTime));
                    OutofREMStagesByBout = cat(1, OutofREMStagesByBout, reshape(OutofStageMatrix, 1, nFlankWindowEpochs, nStages));
                end

                % TODO: clarify whether post-window REM classification is correct at edge
                if End <= TotEpochs - UnstableWindowEpochs
                    PostWindowScores = isREM(End+1:End+UnstableWindowEpochs);
                else
                    continue
                end

                Row = Metadata(RecordingIdx, :);
                Row.BoutIdx = BoutIdx;
                Row.PostWindowREMPercent = 100*mean(PostWindowScores);
                OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata, Row);
            end
        end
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

save(fullfile(CacheDir, CacheName), 'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'UniqueMetadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')
