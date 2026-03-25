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
SplitBandwidthValue = Parameters.SplitBandwidthValue;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

ResultsFolder = check_folder(fullfile(Paths.Results, 'Transitions'));
PlotCacheName = 'TransitionPlotData.mat';
nQuantileBins = 3; % plus one separate 0% REM bin


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'BandLabels')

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
%%% Plot data

nBands = size(OutofREMTransitionsByBout, 2);
nTime = size(OutofREMTransitionsByBout, 3);
nBins = size(PostREMBins, 1);

PlotData = struct();
PlotData.BandLabels = BandLabels;
PlotData.TransitionTime = TransitionTime/60;
PlotData.PostREMBins = PostREMBins;
PlotData.PostREMLabels = PostREMLabels;
PlotData.OutofREMTransitionsByBout = OutofREMTransitionsByBout;
PlotData.OutofREMTransitionMetadata = OutofREMTransitionMetadata;
PlotData.SplitBandwidthValue = SplitBandwidthValue;

save(fullfile(CacheDir, PlotCacheName), 'PlotData')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Grouping

OutofREMTransitionMetadata.Bandwidth = repmat({'Narrow'}, size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.Bandwidth(OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue) = {'Broad'};

BandwidthGroups = {'Narrow', 'Broad'};
BandwidthLabels = {'Narrow-band', 'Broad-band'};
Colors = chART.color_picker([1, nBins+1], '', 'blue');

PlotProps.Axes.xPadding = 0;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 20;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem transitions by subsequent REM amount

figure('Units','centimeters', 'Position',[0 0 12 25])
Grid = [numel(BandLabels), numel(BandwidthGroups)];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        KeepGroup = strcmp(OutofREMTransitionMetadata.Bandwidth, BandwidthGroups{GroupIdx}) & ...
            OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandLabels{BandIdx}]) > AmplitudeThreshold;
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], true, '', PlotProps);
        hold on
        plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')

        for BinIdx = nBins:-1:1
            if BinIdx == 1
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent == 0;
            else
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent > PostREMBins(BinIdx, 1) & ...
                    OutofREMTransitionMetadata.PostWindowREMPercent <= PostREMBins(BinIdx, 2);
            end

            Data = squeeze(OutofREMTransitionsByBout(KeepGroup & KeepBin, BandIdx, :));
            Data = movmean(Data, 5, 2, 'omitnan');
            Zero = dsearchn(TransitionTime', 0);
            Data(:, Zero:Zero+3) = nan;
            plot_group_average(TransitionTime/60, Data, Colors(BinIdx, :), PlotProps, PostREMLabels{BinIdx})
        end

       if BandIdx ==1
        title(BandwidthLabels{GroupIdx})
       end
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .3, .5, PlotProps)
        end
        if BandIdx == numel(BandLabels) && GroupIdx == 2
            legend('Location', 'northwest')
            set(legend, 'ItemTokenSize', [10 10])
        end
        if BandIdx == numel(BandLabels)
            xlabel('Time (min)')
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
xlim([Time(1), Time(end)])
end
