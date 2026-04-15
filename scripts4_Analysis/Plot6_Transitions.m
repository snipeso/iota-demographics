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

ResultsFolder = check_folder(fullfile(Paths.Results, 'Transitions'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Metadata', 'BandLabels', ...
    'ScoringLabels', 'TargetEpochLength')

TransitionTimeMinutes = TransitionTime / 60;
PostREMCategoryLabels = {'0%', '<50%', '50-80%', '90-100%'};
BandwidthLabels = {'Narrowband', 'Broadband'};
BandwidthColors = flip(chART.color_picker(2));

Metadata.Bandwidth = Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
OutofREMTransitionMetadata.Bandwidth = ...
    OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

PostREMPercent = OutofREMTransitionMetadata.PostWindowREMPercent;
OutofREMTransitionMetadata.PostREMCategory = ones(size(PostREMPercent));
OutofREMTransitionMetadata.PostREMCategory(PostREMPercent > 0 & PostREMPercent <= 50) = 2;
OutofREMTransitionMetadata.PostREMCategory(PostREMPercent > 50 & PostREMPercent <= 80) = 3;
OutofREMTransitionMetadata.PostREMCategory(PostREMPercent > 80) = 4;

RemoveBands = ismember(BandLabels, {'Delta', 'Gamma'});
BandLabels(RemoveBands) = [];
TransitionsIntoREM(:, RemoveBands, :) = [];
TransitionsOutofREM(:, RemoveBands, :) = [];
OutofREMTransitionsByBout(:, RemoveBands, :) = [];

for BandIdx = 1:numel(BandLabels)
    BandName = BandLabels{BandIdx};
    LowAmpREM = Metadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    LowAmpBout = OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;

    TransitionsIntoREM(LowAmpREM, BandIdx, :) = nan;
    TransitionsOutofREM(LowAmpREM, BandIdx, :) = nan;
    OutofREMTransitionsByBout(LowAmpBout, BandIdx, :) = nan;
end

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, Metadata, 'Participant');
[TransitionsOutofREM, Metadata, ~] = average_by_metadata(TransitionsOutofREM, Metadata, 'Participant');

SmoothEpochs = 10;
TransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
TransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');
OutofREMTransitionsByBout = movmean(OutofREMTransitionsByBout, SmoothEpochs, 3, 'omitnan');

BandColors = oscip.plot.get_band_colors(BandLabels);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable transitions, all bands

figure('Units', 'centimeters', 'Position', [0 0 18 8])
Grid = [1, 2];
YLim = [-1.3 1.6];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
for BandIdx = 1:numel(BandLabels)
    Data = reshape(TransitionsIntoREM(:, BandIdx, :), size(TransitionsIntoREM, 1), []);
    Data = Data(any(~isnan(Data), 2), :);
    if isempty(Data)
        continue
    end
    plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
        'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM onset')
ylabel('z-scored power')
xlabel('Time (min)')
legend('Location', 'northeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:numel(BandLabels)
    Data = reshape(TransitionsOutofREM(:, BandIdx, :), size(TransitionsOutofREM, 1), []);
    Data = Data(any(~isnan(Data), 2), :);
    if isempty(Data)
        continue
    end
    plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
        'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM offset')
xlabel('Time (min)')

chART.save_figure('StableTransitions_AllBands.svg', ResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stage composition for stable transitions

figure('Units', 'centimeters', 'Position', [0 0 18 8])
Grid = [1, 2];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesIntoREM, TargetEpochLength, 'before', ScoringLabels, PlotProps, 'count')
axis tight
title('REM onset')
legend('Location', 'northwest')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesOutofREM, TargetEpochLength, 'after', ScoringLabels, PlotProps, 'count')
axis tight
title('REM offset')

chART.save_figure('StableTransitions_Stages.svg', ResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem stage composition by subsequent not-REM amount

PlotProps.Axes.xPadding = 3;
PlotProps.Axes.yPadding = 3;
PlotProps.Figure.Padding = 20;

figure('Units', 'centimeters', 'Position', [0 0 18 6])
Grid = [1, numel(PostREMCategoryLabels)];

for BinIdx = 1:numel(PostREMCategoryLabels)
    chART.sub_plot([], Grid, [1, BinIdx], [], true, '', PlotProps);
    KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
    plot_stacked_bar_stages(OutofREMStagesByBout(KeepBin, :, :), ...
        TargetEpochLength, 'after', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    title(PostREMCategoryLabels{BinIdx})

    if BinIdx == numel(PostREMCategoryLabels)
        ylabel('% bouts')
        legend('Location', 'northeast')
        set(legend, 'ItemTokenSize', [10 10])
    end
end

chART.save_figure('TransitionsOutofREM_Stages_ByNotREM.svg', ResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable iota transitions by bandwidth

figure('Units', 'centimeters', 'Position', [0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

for PlotIdx = 1:2
    if PlotIdx == 1
        TransitionData = TransitionsIntoREM;
    else
        TransitionData = TransitionsOutofREM;
    end

    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on

    Data = reshape(TransitionData(:, BetaIdx, :), size(TransitionData, 1), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', [.7 .7 .7], 'LineWidth', 2, 'DisplayName', 'Beta')
    end

    Data = reshape(TransitionData(~Metadata.Bandwidth, IotaIdx, :), nnz(~Metadata.Bandwidth), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', BandwidthColors(1, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{1})
    end

    Data = reshape(TransitionData(Metadata.Bandwidth, IotaIdx, :), nnz(Metadata.Bandwidth), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', BandwidthColors(2, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{2})
    end

    chART.set_axis_properties(PlotProps)
    xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
    ylim(YLim)
    xlabel('Time (min)')

    if PlotIdx == 1
        title('Iota Into REM')
        ylabel('z-scored periodic power')
    else
        title('Iota Out of REM')
        legend off
    end
end

chART.save_figure('StableTransitions_IotaBandwidth.svg', ResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable iota transitions by bandwidth, age matched

MetadataUnique = unique_metadata(Metadata);
[MetadataBB, MetadataNB] = match_participants( ...
    MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota > SplitBandwidthValue, false, 5);
KeepMatched = ismember(Metadata.Participant, [MetadataBB.Participant; MetadataNB.Participant]);

figure('Units', 'centimeters', 'Position', [0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

for PlotIdx = 1:2
    if PlotIdx == 1
        TransitionData = TransitionsIntoREM;
    else
        TransitionData = TransitionsOutofREM;
    end

    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on

    Data = reshape(TransitionData(KeepMatched, BetaIdx, :), nnz(KeepMatched), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', [.7 .7 .7], 'LineWidth', 2, 'DisplayName', 'Beta')
    end

    Keep = KeepMatched & ~Metadata.Bandwidth;
    Data = reshape(TransitionData(Keep, IotaIdx, :), nnz(Keep), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', BandwidthColors(1, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{1})
    end

    Keep = KeepMatched & Metadata.Bandwidth;
    Data = reshape(TransitionData(Keep, IotaIdx, :), nnz(Keep), []);
    Data = Data(any(~isnan(Data), 2), :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', BandwidthColors(2, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{2})
    end

    chART.set_axis_properties(PlotProps)
    xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
    ylim(YLim)
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    xlabel('Time (min)')

    if PlotIdx == 1
        title('Iota Into REM')
        ylabel('z-scored periodic power')
        legend('Location', 'southeast')
        set(legend, 'ItemTokenSize', [10 10])
    else
        title('Iota Out of REM')
    end
end

chART.save_figure('StableTransitions_IotaBandwidth_ControlAge.svg', ResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem transitions by subsequent REM amount

GroupLabels = {'Narrow-band', 'Broad-band'};
PostREMColors = chART.color_picker([1, numel(PostREMCategoryLabels) + 1], '', 'blue');

figure('Units', 'centimeters', 'Position', [0 0 12 25])
Grid = [numel(BandLabels), 2];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:2
        KeepGroup = OutofREMTransitionMetadata.Bandwidth == (GroupIdx == 2);

        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], true, '', PlotProps);
        hold on

        for BinIdx = numel(PostREMCategoryLabels):-1:1
            Keep = KeepGroup & OutofREMTransitionMetadata.PostREMCategory == BinIdx;
            Data = reshape(OutofREMTransitionsByBout(Keep, BandIdx, :), nnz(Keep), []);
            Data = Data(any(~isnan(Data), 2), :);
            if isempty(Data)
                continue
            end
            plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
                'Color', PostREMColors(BinIdx, :), 'LineWidth', 2, ...
                'DisplayName', PostREMCategoryLabels{BinIdx})
        end

        chART.set_axis_properties(PlotProps)
        xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])

        if BandIdx == 1
            title(GroupLabels{GroupIdx})
        end
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .3, .5, PlotProps)
        end
        if BandIdx == 1 && GroupIdx == 2
            legend('Location', 'northwest')
            set(legend, 'ItemTokenSize', [10 10])
        end
        if BandIdx == numel(BandLabels)
            xlabel('Time (min)')
        end

        plot([0 0], ylim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    end
end

chART.save_figure('TransitionsOutofREM_ByBandwidthAndREM.svg', ResultsFolder, PlotProps)
