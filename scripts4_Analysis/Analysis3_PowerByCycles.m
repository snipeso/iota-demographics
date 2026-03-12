% This analysis captures the dynamics of iota across the night, using
% cycles to divide the night. Data is averaged within each cycle.
% looks at:
% - how iota changes across the night
% - how iota amplitude correlates with bout duration
% - how iota (anti) correlates with REM fragmentation
% - create a table of bouts, each assigned a cycle (later analyses can
% scrunch the data by cycle)

% data is a table, each row is a REM bout with criteria:
% - cycle number
% - REM amount
% - mean uninterrupted REM duration
% - number of REM fragments
% - peak amplitude, frequency, bandidth
% - periodic iota power (based on whole-session average)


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
nBands = numel(BandLabels);
ScoringLabels = Parameters.Labels.ScoringLabels;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;

SourcePower =  fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';

CacheCycleName = 'CyclePeriodicActivity.mat';

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs')


nRecordings = size(Metadata, 1);

CyclePower = table();

for RecordingIdx = 1:nRecordings


    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels') % TODO: rerun everything with simplified artefact detection -.- (includes both sprep and oscip)

    if isempty(PeriodicPower);  continue;   end

    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    PeriodicPower = oscip.utils.adjust_negatives_smoothed_power(PeriodicPower);

    % remove edge channels
    KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
    EpochPowerCore = PeriodicPower(KeepChannels, :, :);
    Chanlocs = Chanlocs(KeepChannels);
    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/EpochLength);

    % save epoch power per band

    CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), 2, Bands, ScoringLabels);

    PowerBands = oscip.average.power_band_by_custom_stage(mean(PeriodicPower, 1, 'omitnan'), ...
        Scoring, ScoringIndexes, FrequenciesPeriodic, CustomBands, MinEpochs);

    % detect sleep cycles using sprep in scoring
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    % loop through cycles
    for CycleIdx = 1:numel(CycleStarts)
        Start = CycleStarts(CycleIdx);
        End = CycleEnds(CycleIdx);
        Scores = Scoring(Start:End);

        % basic cycle information
        Row = Metadata(RecordingIdx, :);

        Row.CycleIdx = CycleIdx;
        nEpochs = (End-Start)+1;
        Row.Duration = nEpochs/EpochLength;
        
        
        for ScoringIdx = 1:numel(ScoringLabels)
            Row.(['prcnt', ScoringLabels{ScoringIdx}]) = nnz(Scores==ScoringIndexes(ScoringIdx))/nEpochs;
            [BoutStarts, BoutEnds] = oscip.utils.data2windows(Scores==ScoringIndexes(ScoringIdx));
            Row.(['boutN' , ScoringLabels{ScoringIdx}]) = numel(BoutStarts);
            Row.(['boutDur' ScoringLabels{ScoringIdx}])
        end

% mean periodic power


% detected peaks

                    CyclePower = cat(1, CyclePower, Row); % Append the row to the CyclePower table

    end

end