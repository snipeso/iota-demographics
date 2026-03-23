%% plot transitions into and out of REM, split by bandwidth
%% plot out-of-rem transitions, split by the amount of REM in the following window

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
PlotProps = Parameters.PlotProps.Manuscript;
CacheDir = Paths.Cache;

ResultsFolder = check_folder(fullfile(Paths.Results, 'Transitions'));
PlotCacheName = 'TransitionPlotData.mat';

SplitBandwidthValue = 6;
nQuantileBins = 3; % plus one separate 0% REM bin


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Metadata', 'BandLabels')

Keep = Metadata.Exists;
Metadata = Metadata(Keep, :);
TransitionsIntoREM = TransitionsIntoREM(Keep, :, :);
TransitionsOutofREM = TransitionsOutofREM(Keep, :, :);

PositiveREM = OutofREMTransitionMetadata.PostWindowREMPercent(OutofREMTransitionMetadata.PostWindowREMPercent > 0);
if isempty(PositiveREM)
    PositiveEdges = [0 100];
else
    PositiveEdges = quantile(PositiveREM, linspace(0, 1, nQuantileBins+1));
    PositiveEdges(1) = 0;
    PositiveEdges(end) = 100;
end

PostREMBins = [0 0; PositiveEdges(1:end-1)', PositiveEdges(2:end)'];
PostREMLabels = {'0% REM'};
for BinIdx = 2:size(PostREMBins, 1)
    PostREMLabels{BinIdx} = [num2str(round(PostREMBins(BinIdx, 1))), '-', num2str(round(PostREMBins(BinIdx, 2))), '% REM'];
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Re-assemble night-level out-of-rem bins

nRecordings = size(Metadata, 1);
nBands = size(TransitionsIntoREM, 2);
nTime = size(TransitionsIntoREM, 3);
nBins = size(PostREMBins, 1);

OutByNightByBin = nan(nRecordings, nBands, nTime, nBins);

for RecordingIdx = 1:nRecordings
    SessionID = Metadata.SessionUnique(RecordingIdx);

    for BinIdx = 1:nBins
        if BinIdx == 1
            KeepBouts = OutofREMTransitionMetadata.SessionUnique == SessionID & ...
                OutofREMTransitionMetadata.PostWindowREMPercent == 0;
        else
            KeepBouts = OutofREMTransitionMetadata.SessionUnique == SessionID & ...
                OutofREMTransitionMetadata.PostWindowREMPercent > PostREMBins(BinIdx, 1) & ...
                OutofREMTransitionMetadata.PostWindowREMPercent <= PostREMBins(BinIdx, 2);
        end

        if ~any(KeepBouts)
            continue
        end

        OutByNightByBin(RecordingIdx, :, :, BinIdx) = mean(OutofREMTransitionsByBout(KeepBouts, :, :), 1, 'omitnan');
    end
end

PlotData = struct();
PlotData.Metadata = Metadata;
PlotData.BandLabels = BandLabels;
PlotData.TransitionTime = TransitionTime/60;
PlotData.PostREMBins = PostREMBins;
PlotData.PostREMLabels = PostREMLabels;
PlotData.IntoREM = TransitionsIntoREM;
PlotData.OutofREM = TransitionsOutofREM;
PlotData.OutofREMByBin = OutByNightByBin;
PlotData.SplitBandwidthValue = SplitBandwidthValue;

save(fullfile(CacheDir, PlotCacheName), 'PlotData')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Grouping

Metadata.Bandwidth = repmat({'Narrow'}, size(Metadata, 1), 1);
Metadata.Bandwidth(Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue) = {'Broad'};

BandwidthGroups = {'Narrow', 'Broad'};
BandwidthLabels = {'Narrow-band', 'Broad-band'};
Colors = chART.color_picker([1, nBins+1], '', 'rainbow');

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% strict transitions into and out of REM by bandwidth

figure('Units','centimeters', 'Position',[0 0 18 20])
Grid = [numel(BandLabels), 4];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        KeepGroup = strcmp(Metadata.Bandwidth, BandwidthGroups{GroupIdx});

        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], false, '', PlotProps);
        plot_group_average(TransitionTime/60, squeeze(TransitionsIntoREM(KeepGroup, BandIdx, :)), [0 0 0], PlotProps)
        title(['Into ', BandwidthLabels{GroupIdx}])
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        chART.sub_plot([], Grid, [BandIdx, GroupIdx+2], [], false, '', PlotProps);
        plot_group_average(TransitionTime/60, squeeze(TransitionsOutofREM(KeepGroup, BandIdx, :)), [0 0 0], PlotProps)
        title(['Out ', BandwidthLabels{GroupIdx}])
    end
end

chART.save_figure('TransitionsIntoOutByBandwidth.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem transitions by subsequent REM amount

figure('Units','centimeters', 'Position',[0 0 12 20])
Grid = [numel(BandLabels), numel(BandwidthGroups)];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        KeepGroup = strcmp(Metadata.Bandwidth, BandwidthGroups{GroupIdx});
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], false, '', PlotProps);
        hold on
        plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')

        for BinIdx = 1:nBins
            Data = squeeze(OutByNightByBin(KeepGroup, BandIdx, :, BinIdx));
            plot_group_average(TransitionTime/60, Data, Colors(BinIdx, :), PlotProps, PostREMLabels{BinIdx})
        end

        title(BandwidthLabels{GroupIdx})
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end
        if BandIdx == 1 && GroupIdx == 2
            legend('Location', 'northwest')
            set(legend, 'ItemTokenSize', [10 10])
        end
    end
end

chART.save_figure('TransitionsOutofREM_ByBandwidthAndREM.svg', ResultsFolder, PlotProps)


function plot_group_average(Time, Data, Color, PlotProps, Label)

if nargin < 5
    Label = '';
end

if isvector(Data)
    Data = reshape(Data, 1, []);
end

ValidRows = any(~isnan(Data), 2);
Data = Data(ValidRows, :);
if isempty(Data)
    axis off
    return
end

hold on
plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
plot(Time, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', Label)
chART.set_axis_properties(PlotProps)
xlabel('Time (min)')
ylabel('Periodic power')
xlim([Time(1), Time(end)])
end
