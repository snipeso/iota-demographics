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

Metadata(:, contains(Metadata.Properties.VariableNames, '_Power_')) = [];

nRecordings = size(Metadata, 1);

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, {'CycleStart', 'CycleIdx', 'CycleDur', 'REMDur', 'meanREMDur', 'prcntREM'});
% Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'CustomPower', 'Peak'}); % TODO
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'CustomPower'});

Colors = [0 0 0;
    chART.color_picker(1, '', 'green');
    chART.color_picker(1, '', 'blue');
    chART.color_picker(1, '', 'purple');
    chART.color_picker(1, '', 'yellow');
    chART.color_picker(1, '', 'red')];
CycleData = table();

PlotBands = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};

for RecordingIdx = 1:nRecordings


    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Time') % TODO: rerun everything with simplified artefact detection -.- (includes both sprep and oscip)

    if isempty(EpochPower);  continue;   end

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower); % ? Wasn't smoothed yet.

    % remove edge channels
    KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
    EpochPowerCore = EpochPower(KeepChannels, :, :);
    PeriodicPowerCore = PeriodicPower(KeepChannels, :, :);
    Chanlocs = Chanlocs(KeepChannels);
    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/Parameters.EpochLengths.(Dataset));


    % compute periodic power for all channels but only REM
    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPowerCore, Frequencies, Scoring, 1, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    % detect sleep cycles using sprep in scoring
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    % loop through cycles
    isREM = Scoring==1;

    figure('Units','centimeters', 'Position',[0 0 20 10])
ws    for CycleIdx = 1:numel(CycleStarts)
        Start = CycleStarts(CycleIdx);
        End = CycleEnds(CycleIdx);
        Scores = isREM;
        Scores(1:Start-1) = false;
        Scores(End+1:end) = false;

        if ~any(Scores)
            continue
        end

        % basic cycle information
        Row = Metadata(RecordingIdx, :);
        Row.CycleStart = Time(Start);
        Row.CycleIdx = CycleIdx;
        nEpochs = (End-Start)+1;
        Row.CycleDur = nEpochs*EpochLength/60;
        Row.REMDur = nnz(Scores)*EpochLength/60;
        Row.prcntREM = nnz(Scores)/numel(Scores);

        [REMStarts, REMEnds] = sprep.utils.data2windows(Scores);
        Row.meanREMDur = mean(REMEnds-REMStarts)*EpochLength/60; % an index of fragmentation

        for BandIdx = 1:numel(BandLabels)

            % narrow down to the individual peak frequency for each band
            Frequency = Metadata.(['R_PeakFrequency_', BandLabels{BandIdx}])(RecordingIdx);
            Bandwidth = Metadata.(['R_PeakBandwidth_', BandLabels{BandIdx}])(RecordingIdx);

            if isnan(Frequency)
                Range = Bands.(BandLabels{BandIdx})';

            else
                Range = Frequency + [-Bandwidth; Bandwidth];
            end

            RangeIndexes = dsearchn(FrequenciesPeriodic', Frequency + [-Bandwidth; Bandwidth]);

            Power = squeeze(mean(PeriodicPowerCore(:, :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'));

            % identify the top channels of that frequency for REM sleep
            [~, MaxCh] = maxk(mean(Power(:, Scores), 2, 'omitnan'), 10);

            % average
            BandPower = mean(Power(MaxCh, :), 1, 'omitnan');

            % TODO: get custom peak for each cycle, to see if frequency changes

            % mean periodic power
            Row.(['CustomPower_', BandLabels{BandIdx}]) = mean(BandPower(Start:End), 'omitnan');
                hold on
                plot(Time, smooth(BandPower, 30), 'LineWidth',2, 'Color', Colors(BandIdx, :))
            
        end
        CycleData = cat(1, CycleData, Row); % Append the row to the CyclePower table
    end

    Core = extractBetween(Filepath, [Dataset, '\'], '.mat');
    Filename = ['Timecourses_', Core, '.png'];
    Path = extractBefore(Filepath, Core);
    legend(PlotBands)
    chART.save_figure(Filename, Path, Parameters.PlotProps.Manuscript)

    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheCycleName), 'CycleData',  'Metadata')