% Tracks periodic band power across sleep cycles. Uses cycle detection
% on the scoring, then averages band power within the REM portion of each
% cycle. Band power is computed at each recording's individual peak frequency
% (from Analysis2). Produces a table where each row is a REM bout with:
% cycle index, REM amount, fragmentation metrics, and per-band periodic power.
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat (for individual peak frequencies)
% Outputs: CyclePeriodicActivity.mat (CycleData, Metadata)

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

PlotColors = select_band_colors(BandLabels);
PlotProps = Parameters.PlotProps.Manuscript;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;

DrawPlots = true;

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheCycleName = 'CyclePeriodicActivity.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs', 'Top10ChannelsREMBands')

Metadata(:, contains(Metadata.Properties.VariableNames, '_Power_')) = []; % not going to use, and it just adds clutter

nRecordings = size(Metadata, 1);

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, {'CycleStart', 'CycleIdx', 'CycleDur', 'REMDur', 'meanREMDur', 'prcntREM', 'nREMbouts', 'stageChangeRate'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'CustomPower'});

CycleData = table();


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    % load and clean data
    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Time') % TODO: rerun everything with simplified artefact detection

    if isempty(PeriodicPower);  continue;   end

    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/EpochLength);


    %%% per-epoch band power at individual peak frequency
    isREM = Scoring == 1;
    BandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, Metadata, RecordingIdx, BandLabels, Top10ChannelsREMBands, Chanlocs);



    %%% loop through cycles and average band power within each REM bout
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    for CycleIdx = 1:numel(CycleStarts)
        Start = CycleStarts(CycleIdx);
        End = CycleEnds(CycleIdx);
        REMCycleScores = isREM;
        REMCycleScores(1:Start-1) = false; % ignore all epochs before cycle
        REMCycleScores(End+1:end) = false; % ignore those after

        if ~any(REMCycleScores)
            continue
        end

        Row = Metadata(RecordingIdx, :);
        Row.CycleStart = Time(Start);
        Row.CycleIdx = CycleIdx;
        nEpochs = (End-Start)+1;
        Row.CycleDur = nEpochs*EpochLength/60;
        Row.REMDur = nnz(REMCycleScores)*EpochLength/60;
        Row.prcntREM = nnz(REMCycleScores)/numel(REMCycleScores);

        [REMStarts, REMEnds] = sprep.utils.data2windows(REMCycleScores);
        Row.meanREMDur = mean(REMEnds-REMStarts)*EpochLength/60;
        Row.nREMbouts = numel(REMStarts);
        Row.stageChangeRate =  Row.nREMbouts/Row.REMDur;

        for BandIdx = 1:nBands
            Row.(['CustomPower_', BandLabels{BandIdx}]) = mean(BandPowerByEpoch(BandIdx, Start:End), 'omitnan');
        end

        CycleData = cat(1, CycleData, Row);
    end

    %%% optional timecourse plot
    if DrawPlots
        close all
        plot_band_timecourses(Time, Scoring, BandPowerByEpoch, BandLabels, PlotColors, PlotProps, ...
            CycleStarts, CycleEnds, ScoringIndexes, ScoringLabels)
        Parts = split(Filepath, '\');
        Core = extractBefore(Parts{end}, '.mat');
        Filename = ['Bandcourses_', Core, '.png'];
        Path = extractBefore(Filepath, Core);
        chART.save_figure(Filename, Path, PlotProps)
    end

    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheCycleName), 'CycleData', 'Metadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function BandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, Metadata, RecordingIdx, BandLabels, Top10ChannelsREMBands, Chanlocs)
% For each band, averages periodic power across the top 10 REM channels
% within the individual peak frequency range.

nBands = numel(BandLabels);
nEpochs = size(PeriodicPower, 2);
BandPowerByEpoch = nan(nBands, nEpochs);

for BandIdx = 1:nBands
    Frequency = Metadata.(['R_PeakFrequency_', BandLabels{BandIdx}])(RecordingIdx);
    Bandwidth = Metadata.(['R_PeakBandwidth_', BandLabels{BandIdx}])(RecordingIdx);

    if isnan(Frequency)
        continue
    end

    Range = Frequency + [-Bandwidth, Bandwidth];
    RangeIndexes = sort(dsearchn(FrequenciesPeriodic', Range(:)));
    Power = squeeze(mean(PeriodicPower(:, :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'));
    Labels = squeeze(Top10ChannelsREMBands(RecordingIdx, BandIdx, :));
    Labels(isnan(Labels)) = [];
    BandChannels = labels2indexes(Labels, Chanlocs);
    BandPowerByEpoch(BandIdx, :) = mean(Power(BandChannels, :), 1, 'omitnan');
end
end


function plot_band_timecourses(Time, Scoring, BandPowerByEpoch, BandLabels, PlotColors, PlotProps, CycleStarts, CycleEnds, ScoringIndexes, ScoringLabels)
% Plots smoothed per-band power timecourses with a sleep-cycle hypnogram
% underneath, then saves the figure.

Time(Time == 0) = nan; % zeros are a data quality issue, not true midnight

figure('Units','centimeters', 'Position',[0 0 18 12])

chART.sub_plot([], [2 1], [1 1], [], true, '', PlotProps);
hold on
for PlotIdx = 1:numel(BandLabels)
    BandIdx = strcmp(BandLabels, BandLabels{PlotIdx});
    if ~any(BandIdx); continue; end
    plot(Time, smoothdata(BandPowerByEpoch(BandIdx, :), 'movmean', 30, 'omitnan'), 'LineWidth', 2, ...
        'Color', PlotColors(PlotIdx, :))
end
legend(BandLabels, 'Location','northwest')
xlabel('Time (h)')
axis tight
Ax1 = gca;

chART.sub_plot([], [2 1], [2 1], [], true, '', PlotProps);
sprep.plot.sleep_cycles(Scoring, Time, CycleStarts, CycleEnds, ScoringIndexes, ScoringLabels)
xlim([0, max(Time)])
Ax2 = gca;
linkaxes([Ax1, Ax2], 'x')
end
