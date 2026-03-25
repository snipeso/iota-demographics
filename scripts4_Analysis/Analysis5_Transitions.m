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

Metadata.Exists = false(nRecordings, 1);

TransitionsIntoREM = nan(nRecordings, nBands, nTime);
TransitionsOutofREM = TransitionsIntoREM;
StagesIntoREM = nan(nRecordings, nTime, nStages);
StagesOutofREM = StagesIntoREM;

OutofREMTransitionsByBout = nan(0, nBands, nTime);
OutofREMStagesByBout = nan(0, nTime, nStages);

OutofREMTransitionMetadata = table();
Chanlocs = [];

for RecordingIdx = 1:nRecordings
    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file'); continue; end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs')
    if isempty(PeriodicPower); continue; end

    EpochLength = Parameters.EpochLengths.(Dataset);
    UpsampleFactor = EpochLength/TargetEpochLength;
    MinBoutEpochs = ceil(MinBoutMinutes*60/TargetEpochLength);
    FlankWindowEpochs = ceil(FlankWindow*60/TargetEpochLength);
    UnstableWindowEpochs = ceil(UnstableWindowMinutes*60/TargetEpochLength);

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

    
    for BoutIdx = 1:nBouts
        Start = Starts(BoutIdx);
        End = Ends(BoutIdx);
        
        BandStart = max(Start-FlankWindowEpochs, 1);
        BandEnd = min(End+FlankWindowEpochs, numel(isREM));
        BoutBandPower = AverageBandPower(:, BandStart:BandEnd );
        BoutMean = mean(BoutBandPower, 2, 'omitnan');
         BoutSTD = std(BoutBandPower, 0, 2, 'omitnan');

        if Start > FlankWindowEpochs
            IntoTransition = AverageBandPower(:, Start-FlankWindowEpochs:Start+FlankWindowEpochs-1);
            IntoStageWindow = Scoring(Start-FlankWindowEpochs:Start+FlankWindowEpochs-1);
            IntoTransition = (IntoTransition - BoutMean) ./ BoutSTD;
            TooManyNans = mean(isnan(IntoTransition), 2) > MaxNanFraction;
            IntoTransition(TooManyNans, :) = nan;

            if ~any(isREM(Start-FlankWindowEpochs:Start-1))
                IntoTransitions(BoutIdx, :, :) = IntoTransition;
                IntoStageMatrix = cat(1, ...
                    stage_matrix_from_point(IntoStageWindow, FlankWindowEpochs, FlankWindowEpochs, 'before'), ...
                    stage_matrix_from_point(IntoStageWindow, FlankWindowEpochs+1, FlankWindowEpochs, 'after'));
                IntoStages(BoutIdx, :, :) = IntoStageMatrix(:, 1:nStages);
            end
        end

        if End <= numel(isREM)-FlankWindowEpochs
            OutofTransition = AverageBandPower(:, End-FlankWindowEpochs+1:End+FlankWindowEpochs);
            OutofStageWindow = Scoring(End-FlankWindowEpochs+1:End+FlankWindowEpochs);
            OutofStageMatrix = cat(1, ...
                stage_matrix_from_point(OutofStageWindow, FlankWindowEpochs, FlankWindowEpochs, 'before'), ...
                stage_matrix_from_point(OutofStageWindow, FlankWindowEpochs+1, FlankWindowEpochs, 'after'));
            OutofTransition = (OutofTransition - BoutMean) ./ BoutSTD;
            TooManyNans = mean(isnan(OutofTransition), 2) > MaxNanFraction;
            OutofTransition(TooManyNans, :) = nan;

            if ~any(isREM(End+1:End+FlankWindowEpochs))
                OutofTransitions(BoutIdx, :, :) = OutofTransition;
                OutofStages(BoutIdx, :, :) = OutofStageMatrix(:, 1:nStages);
            end

            if End <= numel(isREM)-UnstableWindowEpochs
                PostWindowScores = isREM(End+1:End+UnstableWindowEpochs);
            else
                continue
            end

            OutofREMTransitionsByBout = cat(1, OutofREMTransitionsByBout, reshape(OutofTransition, 1, nBands, nTime));
            OutofREMStagesByBout = cat(1, OutofREMStagesByBout, reshape(OutofStageMatrix(:, 1:nStages), 1, nTime, nStages));

            Row = Metadata(RecordingIdx, :);
            Row.BoutIdx = BoutIdx;
            Row.PostWindowREMPercent = 100*mean(PostWindowScores);
            Row.PostWindowNotREMPercent = 100*mean(~PostWindowScores);
            OutofREMTransitionMetadata = cat(1, OutofREMTransitionMetadata, Row);
        end
    end

    TransitionsIntoREM(RecordingIdx, :, :) = mean(IntoTransitions, 1, 'omitnan');
    TransitionsOutofREM(RecordingIdx, :, :) = mean(OutofTransitions, 1, 'omitnan');
    StagesIntoREM(RecordingIdx, :, :) = mean(IntoStages, 1, 'omitnan');
    StagesOutofREM(RecordingIdx, :, :) = mean(OutofStages, 1, 'omitnan');

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheName), 'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Bands', 'BandLabels', 'Metadata', 'Chanlocs', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')
