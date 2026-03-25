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
SplitBandwidthValue = Parameters.SplitBandwidthValue;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

MaskOut = false;

ResultsFolder = check_folder(fullfile(Paths.Results, 'Transitions'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Metadata', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')

%%% adjust data

% adjust metadata
Metadata.Indexes = transpose(1:size(Metadata, 1));
OutofREMTransitionMetadata.Indexes = transpose(1:size(OutofREMTransitionMetadata, 1));

Metadata(~Metadata.Exists, :) = [];

% create boolean for bandwidths
Metadata.Bandwidth = Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
OutofREMTransitionMetadata.Bandwidth = OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

% create categories for Post-REM 
PostREMCategoryLabels = {'0%', '<50%', '50-80%', '90-100%'};
OutofREMTransitionMetadata.PostREMCategory = ones(size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>0 & OutofREMTransitionMetadata.PostWindowREMPercent<=50) = 2;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>50 & OutofREMTransitionMetadata.PostWindowREMPercent<=80) = 3;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>80) = 4;


% ignore these bands to tighten graphics
RMBands = ismember(BandLabels, {'Delta', 'Gamma'}); % don't bother with these bands
BandLabels(RMBands) = [];
TransitionsOutofREM(:, RMBands, :) = [];
TransitionsIntoREM(:, RMBands, :) = [];
OutofREMTransitionsByBout(:, RMBands, :) = [];

nBands = numel(BandLabels);



% nan all transitions that have a peak below threshold
for BandIdx = 1:nBands
    BandName = BandLabels{BandIdx};
    MetadataRM = Metadata.Indexes(Metadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    OutofREMAmplitudeRM = OutofREMTransitionMetadata.Indexes(OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    TransitionsOutofREM(MetadataRM, BandIdx, :) = nan;
    TransitionsIntoREM(MetadataRM, BandIdx, :) = nan;
    OutofREMTransitionsByBout(OutofREMAmplitudeRM, BandIdx, :) = nan;
end

% smooth all transitions
SmoothEpochs = 10;
TransitionsIntoREM = movmedian(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
TransitionsOutofREM = movmedian(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');
OutofREMTransitionsByBout = movmedian(OutofREMTransitionsByBout, SmoothEpochs, 3, 'omitnan');


% hide transition out of REM because usually artefacts
TransitionTimeMinutes = TransitionTime/60;

if MaskOut
    ZeroIdx = dsearchn(TransitionTime', [0; 30]);
    OutMask = false(1, numel(TransitionTime));
    OutMask(ZeroIdx(1):ZeroIdx(2)) = true;

    TransitionsOutofREM(:, :, OutMask) = nan;
    OutofREMTransitionsByBout(:, :, OutMask) = nan;
end

% PlotProps.Axes.xPadding = 0;
% PlotProps.Axes.yPadding = 0;
% PlotProps.Figure.Padding = 20;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable transitions, all bands

%%
BandColors = oscip.plot.get_band_colors(BandLabels);
StableStageRows = Metadata.Indexes;

figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.3 1.6];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    plot_group_average(TransitionTimeMinutes, squeeze(TransitionsIntoREM(:, BandIdx, :)), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
ylabel('z-scored power')
xlabel('Time (min)')
i_plot_zero_line(YLim)
title('REM onset')
legend('Location', 'northeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    plot_group_average(TransitionTimeMinutes, squeeze(TransitionsOutofREM(:, BandIdx, :)), BandColors(BandIdx, :), PlotProps, BandLabels{BandIdx})
end
ylim(YLim)
i_plot_zero_line(YLim)
title('REM offset')
xlabel('Time (min)')

chART.save_figure('StableTransitions_AllBands.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stage composition for stable transitions
%%

figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesIntoREM(StableStageRows, :, :), TargetEpochLength, 'both', ScoringLabels, PlotProps, 'proportion')
ylim([0 100])
ylabel('% recordings')
title('REM onset')
legend('Location', 'northwest')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesOutofREM(StableStageRows, :, :), TargetEpochLength, 'both', ScoringLabels, PlotProps, 'proportion')
ylim([0 100])
title('REM offset')

chART.save_figure('StableTransitions_Stages.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem stage composition by subsequent not-REM amount

%%

[NotREMBinIndex, NotREMEdges] = i_make_quantile_bins(OutofREMTransitionMetadata.PostWindowNotREMPercent, 4, [0 100]);

NotREMBins = [NotREMEdges(1:end-1)', NotREMEdges(2:end)'];
NotREMLabels = cell(1, size(NotREMBins, 1));
for BinIdx = 1:size(NotREMBins, 1)
    NotREMLabels{BinIdx} = [num2str(round(NotREMBins(BinIdx, 1))), '-', num2str(round(NotREMBins(BinIdx, 2))), '% not REM'];
end


figure('Units','centimeters', 'Position',[0 0 18 5])
Grid = [1, 4];

for BinIdx = 1:size(NotREMBins, 1)
    chART.sub_plot([], Grid, [1, BinIdx], [], true, '', PlotProps);
    KeepBin = NotREMBinIndex == BinIdx;
    plot_stacked_bar_stages(OutofREMStagesByBout(KeepBin, :, :), TargetEpochLength, 'both', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    title(NotREMLabels{BinIdx})
    if BinIdx == 1
        ylabel('% bouts')
        legend('Location', 'northwest')
        set(legend, 'ItemTokenSize', [10 10])
    end
end

chART.save_figure('TransitionsOutofREM_Stages_ByNotREM.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable iota transitions by bandwidth
%%

BandwidthLabels = {'Narrow-band', 'Broad-band'};
BandwidthColors = chART.color_picker(2);


IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);


figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

for PlotIdx = 1:2
    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on

    if PlotIdx == 1
        Data = squeeze(TransitionsIntoREM(:, IotaIdx, :));
        BetaData = squeeze(TransitionsIntoREM(:, BetaIdx, :));
    else
        Data = squeeze(TransitionsOutofREM(:, IotaIdx, :));
        BetaData = squeeze(TransitionsOutofREM(:, BetaIdx, :));
    end
    plot_group_average(TransitionTimeMinutes, BetaData, [.7 .7 .7], PlotProps, 'Beta')

    for GroupIdx = 1:2
        KeepGroup = (Metadata.Bandwidth == (GroupIdx == 2));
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

BandwidthLabels = {'Narrow-band', 'Broad-band'};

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

PostREMColors = chART.color_picker([1, size(PostREMBins, 1)+1], '', 'blue');


figure('Units','centimeters', 'Position',[0 0 12 25])
Grid = [numel(BandLabels), 2];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:2
        KeepGroup = (OutofREMTransitionMetadata.Bandwidth == (GroupIdx == 2));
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

% if nargin < 5
%     Label = '';
% end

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


function [BinIndex, BinEdges] = i_make_quantile_bins(Data, nBins, DisplayRange)

if nargin < 3
    DisplayRange = [min(Data) max(Data)];
end

BinIndex = nan(size(Data));
BinEdges = linspace(DisplayRange(1), DisplayRange(2), nBins+1);

if isempty(Data)
    return
end

Valid = ~isnan(Data);
if ~any(Valid)
    return
end

[SortedData, SortOrder] = sort(Data(Valid));
nValid = numel(SortedData);
SortedBins = ceil((1:nValid) * nBins / nValid);
SortedBins(SortedBins < 1) = 1;
SortedBins(SortedBins > nBins) = nBins;

ValidIndexes = find(Valid);
BinIndex(ValidIndexes(SortOrder)) = SortedBins;

for BinIdx = 2:nBins
    ThisBin = SortedData(SortedBins == BinIdx);
    PrevBin = SortedData(SortedBins == (BinIdx-1));
    if isempty(ThisBin)
        BinEdges(BinIdx) = BinEdges(BinIdx-1);
    elseif isempty(PrevBin)
        BinEdges(BinIdx) = min(ThisBin);
    else
        BinEdges(BinIdx) = mean([max(PrevBin), min(ThisBin)]);
    end
end

BinEdges(1) = DisplayRange(1);
BinEdges(end) = DisplayRange(2);
end
