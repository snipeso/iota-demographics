% Tracks periodic band power across sleep cycles. Uses cycle detection
% on the scoring, then averages band power within the REM portion of each
% cycle. Band power is computed at each recording's individual peak frequency
% (from Analysis2). Produces a table where each row is a REM bout with:
% cycle index, REM amount, fragmentation metrics, and per-band periodic power.
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat (for individual peak frequencies)
% Outputs: CyclePeriodicActivity.mat (AllCycleData, Metadata)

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

nRecordings = size(Metadata, 1);

MetadataReference = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'NumCycles', 'CycleStart', 'CycleIdx', 'CycleDur', 'REMDur', 'MeanREMDur', 'PrcntREMCycle',  'PrcntREM', 'NREMBouts', 'REMFragmentationIndex'});
MetadataReference = oscip.utils.setup_blank_columns(MetadataReference, BandLabels, {''}, {'CustomPower', 'PeriodicPower', 'LogPower'});
Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'NumCycles', 'MeanCycleDur', 'MeanREMBoutDur', 'Fragmentation'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'Trend'});

AllCycleData = table();


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings

    %%% load and clean data
    [Filepath, Dataset] = filepath_from_metadata(SourcePower, MetadataReference, RecordingIdx);
    EpochLength = Parameters.EpochLengths.(Dataset);

    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Time')

    if isempty(PeriodicPower);  continue;   end

    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);

    %%% per-epoch band power at individual peak frequency and channels
    isREM = Scoring == 1;
    CustomBandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, ...
        MetadataReference(RecordingIdx, :), squeeze(Top10ChannelsREMBands(RecordingIdx, :, :)), BandLabels, Chanlocs);

    LogBandPowerByEpoch = average_custom_band_channels(EpochPower, Frequencies, ...
        MetadataReference(RecordingIdx, :), squeeze(Top10ChannelsREMBands(RecordingIdx, :, :)), BandLabels, Chanlocs);

    %%% per-epoch standard band power averaged across all channels
    PeriodicBandPower = oscip.average.power_bands(PeriodicPower, Bands, FrequenciesPeriodic);
    PeriodicBandPowerByEpoch = squeeze(mean(PeriodicBandPower, 1, 'omitnan'))'; % (nBands x nEpochs)

    %%% sleep cycle detection
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    %%% overall night metrics
    Metadata.NumCycles(RecordingIdx) = numel(CycleStarts);
    if ~isempty(CycleStarts)
        Metadata.MeanCycleDur(RecordingIdx) = mean((CycleEnds-CycleStarts+1)*EpochLength/60);
    end
    [REMStarts, REMEnds] = sprep.utils.data2windows(isREM);

    if ~isempty(REMStarts)
        Metadata.MeanREMBoutDur(RecordingIdx) = mean((REMEnds-REMStarts)*EpochLength/60);
        Metadata.Fragmentation(RecordingIdx) = numel(REMStarts)/numel(CycleStarts);

    end

    %%% loop through cycles and average band power within each REM bout
    Cycles = assemble_cycle_data(CycleStarts, CycleEnds, isREM, CustomBandPowerByEpoch, PeriodicBandPowerByEpoch, LogBandPowerByEpoch, BandLabels, EpochLength, Time, MetadataReference(RecordingIdx, :));
    AllCycleData = cat(1, AllCycleData, Cycles);


    %%% save overall trend in cycles
    for BandIdx = 1:numel(BandLabels)
        if isempty(Cycles)
            Metadata.(['Trend_', BandLabels{BandIdx}])(RecordingIdx) = nan;
            continue
        end
        BandPower = Cycles.(['CustomPower_', BandLabels{BandIdx}]);
        CycleNums = Cycles.CycleIdx;
        Valid = Cycles.REMDur > Parameters.MinStageMinutes & ~isnan(BandPower);
        if sum(Valid) > 1
            Fit = polyfit(CycleNums(Valid), BandPower(Valid), 1);
            Trend = Fit(1);
        else
            Trend = nan;
        end
        Metadata.(['Trend_', BandLabels{BandIdx}])(RecordingIdx) = Trend;
    end

    %%% optional timecourse plot
    if DrawPlots
        close all
        plot_band_timecourses(Time, Scoring, CustomBandPowerByEpoch, BandLabels, PlotColors, PlotProps, ...
            CycleStarts, CycleEnds, ScoringIndexes, ScoringLabels)
        Parts = split(Filepath, '\');
        Core = extractBefore(Parts{end}, '.mat');
        Filename = ['Bandcourses_', Core, '.png'];
        Path = extractBefore(Filepath, Core);
        chART.save_figure(Filename, Path, PlotProps)
    end

    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheCycleName), 'AllCycleData', 'Metadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function Cycles = assemble_cycle_data(CycleStarts, CycleEnds, isREM, CustomBandPowerByEpoch, PeriodicBandPowerByEpoch, LogBandPowerByEpoch, BandLabels, EpochLength, Time, MetadataRow)
% Returns a table with one row per REM-containing cycle.

Cycles = table();

for CycleIdx = 1:numel(CycleStarts)
    Start = CycleStarts(CycleIdx);
    End = CycleEnds(CycleIdx);
    REMCycleScores = isREM;
    REMCycleScores(1:Start-1) = false;
    REMCycleScores(End+1:end) = false;

    if ~any(REMCycleScores); continue; end

    Row = MetadataRow;
    Row.NumCycles = numel(CycleStarts);
    Row.CycleStart = Time(Start);
    Row.CycleIdx = CycleIdx;
    Row.CycleDur = (End-Start+1)*EpochLength/60;
    Row.REMDur = nnz(REMCycleScores)*EpochLength/60;
    Row.PrcntREMCycle = nnz(REMCycleScores)/numel(REMCycleScores);


    [REMStarts, REMEnds] = sprep.utils.data2windows(REMCycleScores);
    Row.MeanREMDur = mean(REMEnds-REMStarts)*EpochLength/60;
    Row.NREMBouts = numel(REMStarts);
    Row.REMFragmentationIndex = Row.NREMBouts/(Row.REMDur/60);
    Row.PrcntREM = nnz(REMCycleScores)/(REMEnds(end)- REMStarts(1)+1);
    for BandIdx = 1:numel(BandLabels)
        Row.(['CustomPower_', BandLabels{BandIdx}]) = mean(CustomBandPowerByEpoch(BandIdx, REMCycleScores), 'omitnan');
        Row.(['PeriodicPower_', BandLabels{BandIdx}]) = mean(PeriodicBandPowerByEpoch(BandIdx, REMCycleScores), 'omitnan');
        Row.(['LogPower_', BandLabels{BandIdx}]) = mean(LogBandPowerByEpoch(BandIdx, REMCycleScores), 'omitnan');
    end

    Cycles = cat(1, Cycles, Row);
end
end


function BandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, MetadataRow, Top10Channels, BandLabels, Chanlocs)
% For each band, averages periodic power across the top 10 REM channels
% within the individual peak frequency range.

nBands = numel(BandLabels);
nEpochs = size(PeriodicPower, 2);
BandPowerByEpoch = nan(nBands, nEpochs);

for BandIdx = 1:nBands
    Frequency = MetadataRow.(['R_PeakFrequency_', BandLabels{BandIdx}]);
    Bandwidth = MetadataRow.(['R_PeakBandwidth_', BandLabels{BandIdx}])/2;

    if isnan(Frequency)
        continue
    end

    Range = Frequency + [-Bandwidth, Bandwidth];
    RangeIndexes = sort(dsearchn(FrequenciesPeriodic', Range(:)));
    Power = squeeze(mean(PeriodicPower(:, :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'));
    Labels = Top10Channels(BandIdx, :);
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
plot(Time, mat2gray(Scoring, [0 1]), 'Color',[.8 .8 .8], 'HandleVisibility','off')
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
