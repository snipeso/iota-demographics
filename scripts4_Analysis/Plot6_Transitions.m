%% plot stable transitions into and out of REM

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
AmplitudeThreshold = 0.2;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Metadata', 'BandLabels')

if ismember('Exists', Metadata.Properties.VariableNames)
    Keep = Metadata.Exists;
    Metadata = Metadata(Keep, :);
    TransitionsIntoREM = TransitionsIntoREM(Keep, :, :);
    TransitionsOutofREM = TransitionsOutofREM(Keep, :, :);
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Plot data

nBands = size(TransitionsIntoREM, 2);
nTime = size(TransitionsIntoREM, 3);
TransitionTimeMinutes = TransitionTime/60;
ZeroIdx = dsearchn(TransitionTime', 0);
OutMask = false(1, numel(TransitionTime));
OutMask(ZeroIdx:min(ZeroIdx+3, numel(TransitionTime))) = true;
PlotBandMask = ~ismember(BandLabels, {'Delta', 'Gamma'});
PlotBandLabels = BandLabels(PlotBandMask);

PositiveREM = OutofREMTransitionMetadata.PostWindowREMPercent(OutofREMTransitionMetadata.PostWindowREMPercent > 0);
if isempty(PositiveREM)
    PositiveEdges = [0 100];
else
    PositiveEdges = quantile(PositiveREM, linspace(0, 1, 4));
    PositiveEdges(1) = 0;
    PositiveEdges(end) = 100;
end

PostREMBins = [0 0; PositiveEdges(1:end-1)', PositiveEdges(2:end)'];
PostREMLabels = {'0% REM'};
for BinIdx = 2:size(PostREMBins, 1)
    PostREMLabels{BinIdx} = [num2str(round(PostREMBins(BinIdx, 1))), '-', num2str(round(PostREMBins(BinIdx, 2))), '% REM'];
end

PlotData = struct();
PlotData.BandLabels = BandLabels;
PlotData.TransitionTime = TransitionTimeMinutes;
PlotData.TransitionsIntoREM = TransitionsIntoREM;
PlotData.TransitionsOutofREM = TransitionsOutofREM;
PlotData.Metadata = Metadata;
PlotData.OutofREMTransitionsByBout = OutofREMTransitionsByBout;
PlotData.OutofREMTransitionMetadata = OutofREMTransitionMetadata;
PlotData.PostREMBins = PostREMBins;
PlotData.PostREMLabels = PostREMLabels;
PlotData.SplitBandwidthValue = SplitBandwidthValue;
PlotData.AmplitudeThreshold = AmplitudeThreshold;

save(fullfile(CacheDir, PlotCacheName), 'PlotData')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Grouping and colors

Metadata.Bandwidth = repmat({'Narrow'}, size(Metadata, 1), 1);
Metadata.Bandwidth(Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue) = {'Broad'};
OutofREMTransitionMetadata.Bandwidth = repmat({'Narrow'}, size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.Bandwidth(OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue) = {'Broad'};

BandwidthGroups = {'Narrow', 'Broad'};
BandwidthLabels = {'Narrow-band', 'Broad-band'};
BandwidthColors = [chART.color_picker(1, '', 'blue'); chART.color_picker(1, '', 'yellow')];
PostREMColors = chART.color_picker([1, size(PostREMBins, 1)+1], '', 'blue');

BandColors = nan(nBands, 3);
for BandIdx = 1:nBands
    BandColors(BandIdx, :) = band_color(BandLabels{BandIdx});
end

PlotProps.Axes.xPadding = 0;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 20;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable transitions, all bands

%%
figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.2 1];
chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
for BandIdx = 1:nBands
    if ~PlotBandMask(BandIdx)
        continue
    end
    Data = squeeze(TransitionsIntoREM(:, BandIdx, :));
    Keep = Metadata.(['R_PeakAmplitude_', BandLabels{BandIdx}]) > AmplitudeThreshold;
    plot_group_average(TransitionTimeMinutes, Data(Keep, :), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
title('Into REM')
legend('Location', 'southeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
for BandIdx = 1:nBands
    if ~PlotBandMask(BandIdx)
        continue
    end
    Data = squeeze(TransitionsOutofREM(:, BandIdx, :));
    Data = apply_transition_mask(Data, OutMask);
    Keep = Metadata.(['R_PeakAmplitude_', BandLabels{BandIdx}]) > AmplitudeThreshold;
    plot_group_average(TransitionTimeMinutes, Data(Keep, :), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
title('Out of REM')

chART.save_figure('StableTransitions_AllBands.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable iota transitions by bandwidth
%%
figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

for PlotIdx = 1:2
    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on
    plot([0 0], [-2 2], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')

    if PlotIdx == 1
        Data = squeeze(TransitionsIntoREM(:, strcmp(BandLabels, 'Iota'), :));
        BetaData = squeeze(TransitionsIntoREM(:, strcmp(BandLabels, 'Beta'), :));

    elseif PlotIdx == 2
        Data = squeeze(TransitionsOutofREM(:, strcmp(BandLabels, 'Iota'), :));
        BetaData = squeeze(TransitionsOutofREM(:, strcmp(BandLabels, 'Beta'), :));

        Data = apply_transition_mask(Data, OutMask);
        BetaData = apply_transition_mask(BetaData, OutMask);
    end
    KeepAmplitude = Metadata.R_PeakAmplitude_Iota > AmplitudeThreshold;
    KeepBetaAmplitude = Metadata.R_PeakAmplitude_Beta > AmplitudeThreshold;
    plot_group_average(TransitionTimeMinutes, BetaData(KeepBetaAmplitude, :), [.7 .7 .7], PlotProps, 'Beta')

    for GroupIdx = 1:numel(BandwidthGroups)
        KeepGroup = strcmp(Metadata.Bandwidth, BandwidthGroups{GroupIdx}) & KeepAmplitude;
        plot_group_average(TransitionTimeMinutes, Data(KeepGroup, :), BandwidthColors(GroupIdx, :), PlotProps, BandwidthLabels{GroupIdx})
    end

    if PlotIdx == 1
        title('Iota Into REM')
        legend('Location', 'southeast')
        set(legend, 'ItemTokenSize', [10 10])
        ylabel('z-scored periodic power')
    else
        title('Iota Out of REM')
    end
ylim(YLim)
xlabel('Time (min)')
end

chART.save_figure('StableTransitions_IotaBandwidth.svg', ResultsFolder, PlotProps)
%%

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

        for BinIdx = size(PostREMBins, 1):-1:1
            if BinIdx == 1
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent == 0;
            else
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent > PostREMBins(BinIdx, 1) & ...
                    OutofREMTransitionMetadata.PostWindowREMPercent <= PostREMBins(BinIdx, 2);
            end

            Data = squeeze(OutofREMTransitionsByBout(KeepGroup & KeepBin, BandIdx, :));
            Data = movmean(Data, 5, 2, 'omitnan');
            Data(:, ZeroIdx:min(ZeroIdx+3, size(Data, 2))) = nan;
            plot_group_average(TransitionTimeMinutes, Data, PostREMColors(BinIdx, :), PlotProps, PostREMLabels{BinIdx})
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

Data = movmedian(Data, 10, 2, 'omitnan');

hold on
plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
plot(Time, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', Label)
chART.set_axis_properties(PlotProps)
xlim([Time(1), Time(end)])
end


function Data = apply_transition_mask(Data, Mask)

if isvector(Data)
    Data = reshape(Data, 1, []);
end

Data(:, Mask) = nan;
end


function Color = band_color(BandLabel)

switch BandLabel
    case 'Iota'
        Color = chART.color_picker(1, '', 'red');
    case 'Beta'
        Color = chART.color_picker(1, '', 'yellow');
    case 'Theta'
        Color = chART.color_picker(1, '', 'green');
    case 'Alpha'
        Color = chART.color_picker(1, '', 'blue');
    case 'Sigma'
        Color = chART.color_picker(1, '', 'purple');
    otherwise
        Color = chART.color_picker(1);
end
end
