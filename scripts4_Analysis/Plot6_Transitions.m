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

SplitBandwidthValue = 6;
AmplitudeThreshold = 0.2;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Metadata', 'BandLabels')

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Plot data

nBands = numel(BandLabels);
TransitionTimeMinutes = TransitionTime/60;
ZeroIdx = dsearchn(TransitionTime', 0);
OutMask = false(1, numel(TransitionTime)); % Hide transition out of REM, because artefacts
OutMask(ZeroIdx:min(ZeroIdx+3, numel(TransitionTime))) = true;
PlotBandMask = ~ismember(BandLabels, {'Delta', 'Gamma'}); % don't bother with these bands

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


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Grouping and colors

MetadataBandwidth = Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
OutofREMMetadataBandwidth = OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
BandwidthLabels = {'Narrow-band', 'Broad-band'};
BandwidthColors = [chART.color_picker(1, '', 'blue'); chART.color_picker(1, '', 'yellow')];
PostREMColors = chART.color_picker([1, size(PostREMBins, 1)+1], '', 'blue');

BandColors = nan(nBands, 3);
for BandIdx = 1:nBands
    switch BandLabels{BandIdx}
        case 'Iota'
            BandColors(BandIdx, :) = chART.color_picker(1, '', 'red');
        case 'Beta'
            BandColors(BandIdx, :) = chART.color_picker(1, '', 'yellow');
        case 'Theta'
            BandColors(BandIdx, :) = chART.color_picker(1, '', 'green');
        case 'Alpha'
            BandColors(BandIdx, :) = chART.color_picker(1, '', 'blue');
        case 'Sigma'
            BandColors(BandIdx, :) = chART.color_picker(1, '', 'purple');
        otherwise
            BandColors(BandIdx, :) = chART.color_picker(1);
    end
end

AmplitudeKeep = false(size(Metadata, 1), nBands);
OutofREMAmplitudeKeep = false(size(OutofREMTransitionMetadata, 1), nBands);
for BandIdx = 1:nBands
    BandName = BandLabels{BandIdx};
    AmplitudeKeep(:, BandIdx) = Metadata.(['R_PeakAmplitude_', BandName]) > AmplitudeThreshold;
    OutofREMAmplitudeKeep(:, BandIdx) = OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) > AmplitudeThreshold;
end

TransitionsIntoREMSmoothed = movmedian(TransitionsIntoREM, 10, 3, 'omitnan');
TransitionsOutofREMMasked = TransitionsOutofREM;
TransitionsOutofREMMasked(:, :, OutMask) = nan;
TransitionsOutofREMSmoothed = movmedian(TransitionsOutofREMMasked, 10, 3, 'omitnan');
OutofREMTransitionsByBout = movmean(OutofREMTransitionsByBout, 5, 3, 'omitnan');
OutofREMTransitionsByBout(:, :, OutMask) = nan;

IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);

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
for BandIdx = 1:nBands
    if ~PlotBandMask(BandIdx)
        continue
    end
    plot_group_average(TransitionTimeMinutes, squeeze(TransitionsIntoREMSmoothed(AmplitudeKeep(:, BandIdx), BandIdx, :)), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
i_plot_zero_line(YLim)
title('Into REM')
legend('Location', 'southeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    if ~PlotBandMask(BandIdx)
        continue
    end
    plot_group_average(TransitionTimeMinutes, squeeze(TransitionsOutofREMSmoothed(AmplitudeKeep(:, BandIdx), BandIdx, :)), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
i_plot_zero_line(YLim)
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

    if PlotIdx == 1
        Data = squeeze(TransitionsIntoREMSmoothed(:, IotaIdx, :));
        BetaData = squeeze(TransitionsIntoREMSmoothed(:, BetaIdx, :));
    else
        Data = squeeze(TransitionsOutofREMSmoothed(:, IotaIdx, :));
        BetaData = squeeze(TransitionsOutofREMSmoothed(:, BetaIdx, :));
    end
    plot_group_average(TransitionTimeMinutes, BetaData(AmplitudeKeep(:, BetaIdx), :), [.7 .7 .7], PlotProps, 'Beta')

    for GroupIdx = 1:2
        KeepGroup = (MetadataBandwidth == (GroupIdx == 2)) & AmplitudeKeep(:, IotaIdx);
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
i_plot_zero_line(YLim)
xlabel('Time (min)')
end

chART.save_figure('StableTransitions_IotaBandwidth.svg', ResultsFolder, PlotProps)
%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem transitions by subsequent REM amount

figure('Units','centimeters', 'Position',[0 0 12 25])
Grid = [numel(BandLabels), 2];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:2
        KeepGroup = (OutofREMMetadataBandwidth == (GroupIdx == 2)) & OutofREMAmplitudeKeep(:, BandIdx);
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], true, '', PlotProps);
        hold on

        for BinIdx = size(PostREMBins, 1):-1:1
            if BinIdx == 1
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent == 0;
            else
                KeepBin = OutofREMTransitionMetadata.PostWindowREMPercent > PostREMBins(BinIdx, 1) & ...
                    OutofREMTransitionMetadata.PostWindowREMPercent <= PostREMBins(BinIdx, 2);
            end

            plot_group_average(TransitionTimeMinutes, squeeze(OutofREMTransitionsByBout(KeepGroup & KeepBin, BandIdx, :)), PostREMColors(BinIdx, :), PlotProps, PostREMLabels{BinIdx})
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
        i_plot_zero_line(ylim);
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
plot(Time, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', Label)
chART.set_axis_properties(PlotProps)
xlim([Time(1), Time(end)])
end


function i_plot_zero_line(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
end
