%% plot stable transitions into and out of REM

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
PlotProps = Parameters.PlotProps.Manuscript;
StatsP = Parameters.Stats;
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

% Metadata(~Metadata.Exists, :) = [];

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


% average within participant also across sessions

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, Metadata, 'Participant');
[TransitionsOutofREM, Metadata, ~] = average_by_metadata(TransitionsOutofREM, Metadata, 'Participant');

% smooth all transitions
SmoothEpochs = 10;
TransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
TransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');
OutofREMTransitionsByBout = movmean(OutofREMTransitionsByBout, SmoothEpochs, 3, 'omitnan');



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

figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.3 1.6];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    Data = squeeze(TransitionsIntoREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(YLim)
ylabel('z-scored power')
xlabel('Time (min)')
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM onset')
legend('Location', 'northeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    Data = squeeze(TransitionsOutofREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
    end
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
%%

figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesIntoREM, TargetEpochLength, 'before', ScoringLabels, PlotProps, 'count') % TODO: Problem is that it is tally within each particicipnt, without knowing how many
% ylim([0 100])
axis tight
title('REM onset')
legend('Location', 'northwest')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
plot_stacked_bar_stages(StagesOutofREM, TargetEpochLength, 'after', ScoringLabels, PlotProps, 'count')
% ylim([0 100])
axis tight
title('REM offset')

chART.save_figure('StableTransitions_Stages.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem stage composition by subsequent not-REM amount

%%

PlotProps.Axes.xPadding = 3;
PlotProps.Axes.yPadding = 3;
PlotProps.Figure.Padding = 20;
figure('Units','centimeters', 'Position',[0 0 18 6])
Grid = [1, 4];

for BinIdx = 1:numel(PostREMCategoryLabels)
    chART.sub_plot([], Grid, [1, BinIdx], [], true, '', PlotProps);
    KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
    plot_stacked_bar_stages(OutofREMStagesByBout(KeepBin, :, :), TargetEpochLength, 'after', ScoringLabels, PlotProps, 'proportion')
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
%% Figure 2



BandwidthLabels = {'Narrowband', 'Broadband'};
BandwidthColors = flip(chART.color_picker(2));


IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);


figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

Colors = chART.color_picker([3, 2]);
Colors(:, :, 1) = [];
Colors = permute(Colors, [3, 2, 1]);
ComparisonBandLabels = {'Beta', 'Iota'};
ComparisonDatasetLabels = {'Narrowband', 'Broadband'};


for PlotIdx = 1:2
    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on


 
    if PlotIdx == 1
        NBData = squeeze(TransitionsIntoREM(Metadata.Bandwidth == 0, IotaIdx, :));
        BBData = squeeze(TransitionsIntoREM(Metadata.Bandwidth == 1, IotaIdx, :));
        BetaData = squeeze(TransitionsIntoREM(:, BetaIdx, :));
    else
        NBData = squeeze(TransitionsOutofREM(Metadata.Bandwidth == 0, IotaIdx, :));
        BBData = squeeze(TransitionsOutofREM(Metadata.Bandwidth == 1, IotaIdx, :));
        BetaData = squeeze(TransitionsOutofREM(:, BetaIdx, :));
    end
    Data = BetaData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', [.7 .7 .7], 'LineWidth', 2, 'DisplayName', 'Beta')
    end

    Data = NBData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandwidthColors(1, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{1})
    end

    Data = BBData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandwidthColors(2, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{2})
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
    if PlotIdx == 1
        title('Iota Into REM')
        % legend('Location', 'southeast')
        % set(legend, 'ItemTokenSize', [10 10])
        ylabel('z-scored periodic power')

    else
        title('Iota Out of REM')
        legend off
    end
    ylim(YLim)
    % plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    xlabel('Time (min)')
end

chART.save_figure('StableTransitions_IotaBandwidth.svg', ResultsFolder, PlotProps)

%%

SmoothEpochs = 20;
SmootherTransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
SmootherTransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');

SigmoidsIntoREM = parameterize_transitions(SmootherTransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionTimeMinutes, .3);
SigmoidsOutofREM = parameterize_transitions(SmootherTransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionTimeMinutes, .3);

%% Figure 3: age-match bandwidths

MetadataUnique = unique_metadata(Metadata);

[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota>SplitBandwidthValue, false, 5);

Keep = ismember(Metadata.Participant, [MetadataBB.Participant; MetadataNB.Participant]);

BandwidthLabels = {'Narrowband', 'Broadband'};
BandwidthColors = flip(chART.color_picker(2));


IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);


figure('Units','centimeters', 'Position',[0 0 18 8])
Grid = [1, 2];
YLim = [-1.1 .5];

for PlotIdx = 1:2
    chART.sub_plot([], Grid, [1, PlotIdx], [], true, '', PlotProps);
    hold on


    if PlotIdx == 1
        NBData = squeeze(TransitionsIntoREM(Keep & Metadata.Bandwidth == 0, IotaIdx, :));
        BBData = squeeze(TransitionsIntoREM(Keep & Metadata.Bandwidth == 1, IotaIdx, :));
        BetaData = squeeze(TransitionsIntoREM(Keep, BetaIdx, :));
    else
        NBData = squeeze(TransitionsOutofREM(Keep  & Metadata.Bandwidth == 0, IotaIdx, :));
        BBData = squeeze(TransitionsOutofREM(Keep  & Metadata.Bandwidth == 1, IotaIdx, :));
        BetaData = squeeze(TransitionsOutofREM(Keep, BetaIdx, :));
    end
    Data = BetaData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', [.7 .7 .7], 'LineWidth', 2, 'DisplayName', 'Beta')
    end

    Data = NBData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandwidthColors(1, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{1})
    end

    Data = BBData;
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandwidthColors(2, :), 'LineWidth', 2, 'DisplayName', BandwidthLabels{2})
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])

    if PlotIdx == 1
        title('Iota Into REM')
        legend('Location', 'southeast')
        set(legend, 'ItemTokenSize', [10 10])
        ylabel('z-scored periodic power')


    else
        title('Iota Out of REM')
    end
    ylim(YLim)
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    xlabel('Time (min)')
end

chART.save_figure('StableTransitions_IotaBandwidth_ControlAge.svg', ResultsFolder, PlotProps)




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% out-of-rem transitions by subsequent REM amount
%%
BandwidthLabels = {'Narrow-band', 'Broad-band'};
PostREMColors = chART.color_picker([1, numel(PostREMCategoryLabels)+1], '', 'blue');


figure('Units','centimeters', 'Position',[0 0 12 25])
Grid = [numel(BandLabels), 2];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:2
        KeepGroup = (OutofREMTransitionMetadata.Bandwidth == (GroupIdx == 2));
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], true, '', PlotProps);
        hold on

        for BinIdx = numel(PostREMCategoryLabels):-1:1
            KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
            Data = squeeze(OutofREMTransitionsByBout(KeepGroup & KeepBin, BandIdx, :));
            if isvector(Data)
                Data = reshape(Data, 1, []);
            end
            ValidRows = any(~isnan(Data), 2);
            Data = Data(ValidRows, :);
            if ~isempty(Data)
                plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', PostREMColors(BinIdx, :), 'LineWidth', 2, 'DisplayName', PostREMCategoryLabels{BinIdx})
            end
        end
        chART.set_axis_properties(PlotProps)
        xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])

        if BandIdx ==1
            title(BandwidthLabels{GroupIdx})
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
