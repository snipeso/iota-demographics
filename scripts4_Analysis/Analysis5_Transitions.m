% This script gathers how custom REM-centered band power changes around
% transitions into and out of REM sleep.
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

SourcePower = fullfile(Paths.Processed, 'Specparam');
CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheName = 'Transitions.mat';

MinBoutMinutes = 5;
FlankWindow = 5;
UnstableWindowMinutes = 10;
MaxNanFraction = 1/3;
TargetEpochLength = 10; % seconds


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes')

Metadata.Indexes = transpose(1:size(Metadata, 1));
UniqueMetadata = unique_metadata(Metadata);
nParticipants = size(UniqueMetadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);
nTime = 2*FlankWindow*60/TargetEpochLength;
TransitionTime = (-FlankWindow*60 + TargetEpochLength/2):TargetEpochLength:(FlankWindow*60 - TargetEpochLength/2);
REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

MinBoutEpochs = ceil(MinBoutMinutes*60/TargetEpochLength);
nFlankWindowEpochs = ceil(FlankWindow*60/TargetEpochLength);
UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/TargetEpochLength);

UniqueMetadata.Exists = false(nParticipants, 1);

TransitionsIntoREM = nan(nParticipants, nBands, nTime);
TransitionsOutofREM = TransitionsIntoREM;
StagesIntoREM = nan(nParticipants, nFlankWindowEpochs, nStages);
StagesOutofREM = StagesIntoREM;

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);

OutofREMTransitionMetadata = table();
Chanlocs = [];


for ParticipantIdx = 1:nParticipants
    % Gather all sessions for this participant before averaging transitions.
    RecordingIndexes = Metadata.Indexes(strcmp(Metadata.Participant, UniqueMetadata.Participant{ParticipantIdx}));
    ParticipantIntoTransitions = nan(0, nBands, nTime);
    ParticipantOutofTransitions = nan(0, nBands, nTime);
    ParticipantIntoStages = nan(0, nFlankWindowEpochs, nStages);
    ParticipantOutofStages = nan(0, nFlankWindowEpochs, nStages);

    for RecordingIdx = RecordingIndexes'
        % Load one session and compute session-specific band power.
        [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
        if ~exist(Filepath, 'file'); continue; end

        load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs', 'Time')
        if isempty(PeriodicPower); continue; end

        EpochLength = Parameters.EpochLengths.(Dataset);
        UpsampleFactor = EpochLength/TargetEpochLength;

        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

        CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);

        AverageBandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, ...
            Chanlocs, CustomBands(REMStageIdx), Channels);

        % Z-score within session before concatenating bouts across sessions.
        Mean = mean(AverageBandPower, 2, 'omitnan');
        STD = std(AverageBandPower, 0, 2, 'omitnan');
        AverageBandPower = (AverageBandPower-Mean)./STD;

        % upsample
        AverageBandPower = repelem(AverageBandPower, 1, UpsampleFactor);
        Scoring = repelem(Scoring(:)', UpsampleFactor);
        TotEpochs = numel(Scoring);

        % Find all stable REM bouts in this session.
        isREM = Scoring == REMStageIdx;
        [Starts, Ends] = sprep.utils.data2windows(isREM);
        Durations = Ends - Starts + 1;

        Starts = Starts(Durations >= MinBoutEpochs);
        Ends = Ends(Durations >= MinBoutEpochs);
        nBouts = numel(Starts);

        if nBouts == 0
            continue
        end
        for BoutIdx = 1:nBouts
            % Append valid REM onsets and offsets from this session.
            Start = Starts(BoutIdx);
            End = Ends(BoutIdx);

            if Start > nFlankWindowEpochs

                % select transition
                IntoTransition = AverageBandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);

                % remove bands for which there are too many nans (This could
                % differ by band because of different channel selection)
                TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
                IntoTransition(TooManyNans, :) = nan;

                % add to participant matrices
                if ~any(isREM(Start-nFlankWindowEpochs:Start-1))
                    ParticipantIntoTransitions = cat(1, ParticipantIntoTransitions, reshape(IntoTransition, 1, nBands, nTime));

                    % keep track of stages
                    IntoStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, Start, nFlankWindowEpochs, 'before');
                    ParticipantIntoStages = cat(1, ParticipantIntoStages, reshape(IntoStageMatrix, 1, nFlankWindowEpochs, nStages));
                end
            end

            if End <= TotEpochs-nFlankWindowEpochs
                OutofTransition = AverageBandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);
                TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
                OutofTransition(TooManyNans, :) = nan;

                if ~any(isREM(End+1:End+nFlankWindowEpochs)) % dont save to main transitions if there's any REM that follows
                    ParticipantOutofTransitions = cat(1, ParticipantOutofTransitions, reshape(OutofTransition, 1, nBands, nTime));
                    OutofStageMatrix = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
                    ParticipantOutofStages = cat(1, ParticipantOutofStages, reshape(OutofStageMatrix, 1, nFlankWindowEpochs, nStages));

                    OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, reshape(OutofTransition, 1, nBands, nTime));
                    OutofREMStagesByBout = cat(1, OutofREMStagesByBout, reshape(OutofStageMatrix, 1, nFlankWindowEpochs, nStages));

                end
                % TODO: figure out how to make this clearer, and correct
                if End <= TotEpochs-UnstableWindowEpochs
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

    % Average all session-level bouts into one transition per participant.
    if ~isempty(ParticipantIntoTransitions)
        TransitionsIntoREM(ParticipantIdx, :, :) = mean(ParticipantIntoTransitions, 1, 'omitnan');
        StagesIntoREM(ParticipantIdx, :, :) = mean(ParticipantIntoStages, 1, 'omitnan');
    end
    if ~isempty(ParticipantOutofTransitions)
        TransitionsOutofREM(ParticipantIdx, :, :) = mean(ParticipantOutofTransitions, 1, 'omitnan');
        StagesOutofREM(ParticipantIdx, :, :)= mean(ParticipantOutofStages, 1, 'omitnan');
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
