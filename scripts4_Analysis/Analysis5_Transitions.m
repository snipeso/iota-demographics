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

nRecordings = size(Metadata, 1);
nBands = numel(BandLabels);
nStages = numel(ScoringLabels);
nTime = 2*FlankWindow*60/TargetEpochLength;
TransitionTime = (-FlankWindow*60 + TargetEpochLength/2):TargetEpochLength:(FlankWindow*60 - TargetEpochLength/2);
REMStageIdx = ScoringIndexes(strcmp(ScoringLabels, 'R'));

MinBoutEpochs = ceil(MinBoutMinutes*60/TargetEpochLength);
nFlankWindowEpochs = ceil(FlankWindow*60/TargetEpochLength);
UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/TargetEpochLength);

Metadata.Exists = false(nRecordings, 1);

TransitionsIntoREM = nan(nRecordings, nBands, nTime);
TransitionsOutofREM = TransitionsIntoREM;
StagesIntoREM = nan(nRecordings, nFlankWindowEpochs, nStages);
StagesOutofREM = StagesIntoREM;

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nFlankWindowEpochs, nStages);

OutofREMTransitionMetadata = table();
Chanlocs = [];

for RecordingIdx = 1:nRecordings
    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file'); continue; end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs')
    if isempty(PeriodicPower); continue; end

    EpochLength = Parameters.EpochLengths.(Dataset);
    UpsampleFactor = EpochLength/TargetEpochLength;


    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

    CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);
    BandPower = oscip.average.power_bands(PeriodicPower, CustomBands(REMStageIdx), FrequenciesPeriodic);

    AverageBandPower = nan(nBands, size(BandPower, 2));
    for BandIdx = 1:nBands
        BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
        AverageBandPower(BandIdx, :) = mean(BandPower(BandChannels, :, BandIdx), 1, 'omitnan');
    end

    AverageBandPower = repelem(AverageBandPower, 1, UpsampleFactor);
    Scoring = repelem(Scoring(:)', UpsampleFactor);

    isREM = Scoring == REMStageIdx;
    [Starts, Ends] = sprep.utils.data2windows(isREM);
    Durations = Ends - Starts + 1;

    Starts = Starts(Durations >= MinBoutEpochs);
    Ends = Ends(Durations >= MinBoutEpochs);
    nBouts = numel(Starts);

    if nBouts == 0
        continue
    end

    IntoTransitions = nan(nBouts, nBands, nTime);
    OutofTransitions = nan(nBouts, nBands, nTime);
    IntoStages = nan(nBouts, nTime, nStages);
    OutofStages = nan(nBouts, nTime, nStages);

    KeptStarts = [];
    KeptEnds = [];
    for BoutIdx = 1:nBouts
        Start = Starts(BoutIdx);
        End = Ends(BoutIdx);

        BandStart = max(Start-nFlankWindowEpochs, 1);
        BandEnd = min(End+nFlankWindowEpochs, numel(isREM));
        BoutBandPower = AverageBandPower(:, BandStart:BandEnd );
        BoutMean = mean(BoutBandPower, 2, 'omitnan');
        BoutSTD = std(BoutBandPower, 0, 2, 'omitnan');

        if Start > nFlankWindowEpochs
            IntoTransition = AverageBandPower(:, Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
            IntoStageWindow = Scoring(Start-nFlankWindowEpochs:Start+nFlankWindowEpochs-1);
            IntoTransition = (IntoTransition - BoutMean) ./ BoutSTD;
            TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
            IntoTransition(TooManyNans, :) = nan;

            if ~any(isREM(Start-nFlankWindowEpochs:Start-1))
                IntoTransitions(BoutIdx, :, :) = IntoTransition;
                KeptStarts = cat(1, KeptStarts, Start);
            end
        end

        if End <= numel(isREM)-nFlankWindowEpochs
            OutofTransition = AverageBandPower(:, End-nFlankWindowEpochs+1:End+nFlankWindowEpochs);



            OutofTransition = (OutofTransition - BoutMean) ./ BoutSTD;
            TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
            OutofTransition(TooManyNans, :) = nan;

            if ~any(isREM(End+1:End+nFlankWindowEpochs))
                OutofTransitions(BoutIdx, :, :) = OutofTransition;
                KeptEnds = cat(1, KeptEnds, End);
            end

            if End <= numel(isREM)-UnstableWindowEpochs
                PostWindowScores = isREM(End+1:End+UnstableWindowEpochs);
            else
                continue
            end
            OutofStages = stage_matrix_from_point(Scoring, ScoringIndexes, End, nFlankWindowEpochs, 'after');
            OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, reshape(OutofTransition, 1, nBands, nTime));
            OutofREMStagesByBout = cat(1, OutofREMStagesByBout, reshape(OutofStages, 1, nFlankWindowEpochs, nStages));

            Row = Metadata(RecordingIdx, :);
            Row.BoutIdx = BoutIdx;
            Row.PostWindowREMPercent = 100*mean(PostWindowScores);
            OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata, Row);
        end
    end

    TransitionsIntoREM(RecordingIdx, :, :) = mean(IntoTransitions, 1, 'omitnan');
    TransitionsOutofREM(RecordingIdx, :, :) = mean(OutofTransitions, 1, 'omitnan');
    StagesIntoREM(RecordingIdx, :, :) = stage_matrix_from_point(Scoring, ScoringIndexes, KeptStarts, nFlankWindowEpochs, 'before');
    StagesOutofREM(RecordingIdx, :, :)= stage_matrix_from_point(Scoring, ScoringIndexes, KeptEnds, nFlankWindowEpochs, 'after');

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheName), 'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')
