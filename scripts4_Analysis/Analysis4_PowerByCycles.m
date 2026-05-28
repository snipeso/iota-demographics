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
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);

PlotColors = select_band_colors(BandLabels);
PlotProps = Parameters.PlotProps.Manuscript;

DrawPlots = true;

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheMetadataName = 'AllStagePeaksByBand.mat';
CacheDestinationName = 'CyclePeriodicActivity.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

load(fullfile(CacheDir, CacheMetadataName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs', 'Top10ChannelsREMBands')

nRecordings = size(Metadata, 1);

MetadataCycles = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'NumCycles', 'CycleStart', 'CycleIdx', 'CycleDur', 'REMDur', 'MeanREMDur', 'PrcntREMCycle',  'PrcntREM', 'NREMBouts', 'REMFragmentationIndex'});
MetadataCycles = oscip.utils.setup_blank_columns(MetadataCycles, BandLabels, {''}, {'CustomPower', 'PeriodicPower', 'LogPower'});
Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'NumCycles', 'MeanCycleDur', 'MeanREMBoutDur', 'Fragmentation'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'Trend'});

AllCycleData = table();


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings

    %%% load and clean data
    [Filepath, Dataset] = filepath_from_metadata(SourcePower, MetadataCycles, RecordingIdx);
    EpochLength = Parameters.EpochLengths.(Dataset);

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Time')

    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts); % Not sure why this is included, maybe remove eventually to shrink script

    %%% Prepare power
    CustomBandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, ...
        MetadataCycles(RecordingIdx, :), squeeze(Top10ChannelsREMBands(RecordingIdx, :, :)), BandLabels, Chanlocs);

    PeriodicBandPower = squeeze(oscip.average.power_bands(mean(PeriodicPower, 1, 'omitnan'), Bands, FrequenciesPeriodic));
    LogBandPower = squeeze(oscip.average.power_bands(mean(log(EpochPower), 1, 'omitnan'), Bands, Frequencies));


    %%% Average across cycles

    % detect cycles
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    % gather cycle metadata
    Metadata.NumCycles(RecordingIdx) = numel(CycleStarts);
    Metadata.MeanCycleDur(RecordingIdx) = mean((CycleEnds-CycleStarts+1)*EpochLength/60);

    % gather REM bouts
    isREM = Scoring == 1;
    [REMStarts, REMEnds] = sprep.utils.data2windows(isREM);

    % REM metadata
    Metadata.MeanREMBoutDur(RecordingIdx) = mean((REMEnds-REMStarts)*EpochLength/60);
    Metadata.Fragmentation(RecordingIdx) = numel(REMStarts)/numel(CycleStarts);


    % gather power per cycle
    Cycles = assemble_cycle_data(CycleStarts, CycleEnds, isREM, CustomBandPowerByEpoch, PeriodicBandPower, LogBandPower, ...
        BandLabels, EpochLength, Time, MetadataCycles(RecordingIdx, :));
    AllCycleData = cat(1, AllCycleData, Cycles);

    % give a single number quantifying how power changes across REM
    Metadata(RecordingIdx, :) = trend_across_cycles(Metadata(RecordingIdx, :), Cycles, BandLabels, Parameters.MinStageMinutes);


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

save(fullfile(CacheDir, CacheDestinationName), 'AllCycleData', 'Metadata')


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
        Row.(['CustomPower_', BandLabels{BandIdx}]) = mean(CustomBandPowerByEpoch(REMCycleScores, BandIdx), 'omitnan');
        Row.(['PeriodicPower_', BandLabels{BandIdx}]) = mean(PeriodicBandPowerByEpoch(REMCycleScores, BandIdx), 'omitnan');
        Row.(['LogPower_', BandLabels{BandIdx}]) = mean(LogBandPowerByEpoch(REMCycleScores, BandIdx), 'omitnan');
    end

    Cycles = cat(1, Cycles, Row);
end
end


function BandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, MetadataRow, Top10Channels, BandLabels, Chanlocs)
% For each band, averages periodic power across the top 10 REM channels
% within the individual peak frequency range.

nBands = numel(BandLabels);
nEpochs = size(PeriodicPower, 2);
BandPowerByEpoch = nan(nEpochs, nBands);

for BandIdx = 1:nBands
    Frequency = MetadataRow.(['R_PeakFrequency_', BandLabels{BandIdx}]);
    Bandwidth = MetadataRow.(['R_PeakBandwidth_', BandLabels{BandIdx}])/2;

    if isnan(Frequency)
        continue
    end

    Range = Frequency + [-Bandwidth, Bandwidth];
    RangeIndexes = sort(dsearchn(FrequenciesPeriodic', Range(:)));
    ChannelLabels = Top10Channels(BandIdx, :);
    ChannelLabels(isnan(ChannelLabels)) = [];

    BandPowerByEpoch(:, BandIdx) = mean(mean(PeriodicPower(labels2indexes(ChannelLabels, Chanlocs), :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'), 1, 'omitnan');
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
    plot(Time, smoothdata(BandPowerByEpoch(:, BandIdx), 'movmean', 30, 'omitnan'), 'LineWidth', 2, ...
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


function MetadataRow = trend_across_cycles(MetadataRow, Cycles, BandLabels, MinMinutes)

for BandIdx = 1:numel(BandLabels)
    if isempty(Cycles)
        MetadataRow.(['Trend_', BandLabels{BandIdx}]) = nan;
        continue
    end
    BandPower = Cycles.(['CustomPower_', BandLabels{BandIdx}]);
    CycleNums = Cycles.CycleIdx;
    Valid = Cycles.REMDur > MinMinutes & ~isnan(BandPower);
    if sum(Valid) > 1
        Fit = polyfit(CycleNums(Valid), BandPower(Valid), 1);
        Trend = Fit(1);
    else
        Trend = nan;
    end
    MetadataRow.(['Trend_', BandLabels{BandIdx}]) = Trend;
end

end