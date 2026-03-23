
%% plot transitions into and out of REM, split by either iota peak amplitude (R_PeakAmplitude_Iota), bandwdith, and age




%% plot transitions, split by proportion of not-REM on the other side.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
PlotProps = Parameters.PlotProps.Manuscript;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);

ResultsFolder = check_folder(fullfile(Paths.Results, 'Transitions'));
PlotCacheName = 'TransitionPlotData.mat';

nPeakChannels = 10;
SplitBandwidthValue = 6;
PostREMBins = [0 0;
    0 20;
    20 50;
    50 85;
    85 100.1];
PostREMLabels = {'0% REM', '<20% REM', '20-50% REM', '50-85% REM', '>85% REM'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

TransitionCache = load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StableTransitionsOutofREM', 'UnstableTransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Metadata', 'BandLabels');

TopographyCache = load(fullfile(CacheDir, 'Topographies.mat'), ...
    'CustomTopographies', 'Metadata', 'ScoringLabels');

TransitionsIntoREM = TransitionCache.TransitionsIntoREM;
TransitionsOutofREM = TransitionCache.TransitionsOutofREM;
StableTransitionsOutofREM = TransitionCache.StableTransitionsOutofREM;
UnstableTransitionsOutofREM = TransitionCache.UnstableTransitionsOutofREM;
OutofREMTransitionsByBout = TransitionCache.OutofREMTransitionsByBout;
OutofREMTransitionMetadata = TransitionCache.OutofREMTransitionMetadata;
TransitionTime = TransitionCache.TransitionTime;

MetadataTransitions = TransitionCache.Metadata;
MetadataTopographies = TopographyCache.Metadata;
CustomTopographies = TopographyCache.CustomTopographies;
ScoringLabels = TopographyCache.ScoringLabels;
StageIdxREM = strcmp(ScoringLabels, 'R');

Keep = MetadataTransitions.Exists;
MetadataTransitions = MetadataTransitions(Keep, :);
TransitionsIntoREM = TransitionsIntoREM(Keep, :, :, :);
TransitionsOutofREM = TransitionsOutofREM(Keep, :, :, :);
StableTransitionsOutofREM = StableTransitionsOutofREM(Keep, :, :, :);
UnstableTransitionsOutofREM = UnstableTransitionsOutofREM(Keep, :, :, :);

TopographyKeep = MetadataTopographies.Exists;
MetadataTopographies = MetadataTopographies(TopographyKeep, :);
CustomTopographies = CustomTopographies(TopographyKeep, :, :, :);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Reduce channels to band-wise line plots

TopChannelsByRecording = get_top_channels(MetadataTransitions, MetadataTopographies, CustomTopographies, StageIdxREM, nPeakChannels);

IntoByNight = reduce_transition_matrix(TransitionsIntoREM, TopChannelsByRecording);
OutByNight = reduce_transition_matrix(TransitionsOutofREM, TopChannelsByRecording);
StableOutByNight = reduce_transition_matrix(StableTransitionsOutofREM, TopChannelsByRecording);
UnstableOutByNight = reduce_transition_matrix(UnstableTransitionsOutofREM, TopChannelsByRecording);

[OutByNightByBin, StableMaskByNight, UnstableMaskByNight] = aggregate_outofrem_bins_by_night( ...
    OutofREMTransitionsByBout, OutofREMTransitionMetadata, MetadataTransitions, ...
    TopChannelsByRecording, PostREMBins);

PlotData = struct();
PlotData.Metadata = MetadataTransitions;
PlotData.BandLabels = BandLabels;
PlotData.TransitionTime = TransitionTime/60;
PlotData.SplitBandwidthValue = SplitBandwidthValue;
PlotData.PostREMBins = PostREMBins;
PlotData.PostREMLabels = PostREMLabels;
PlotData.IntoREM = IntoByNight;
PlotData.OutofREMStrict = OutByNight;
PlotData.StableOutofREM = StableOutByNight;
PlotData.UnstableOutofREM = UnstableOutByNight;
PlotData.OutofREMByBin = OutByNightByBin;
PlotData.StableMaskByNight = StableMaskByNight;
PlotData.UnstableMaskByNight = UnstableMaskByNight;

save(fullfile(CacheDir, PlotCacheName), 'PlotData')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Grouping

MetadataTransitions.Bandwidth = repmat({'Narrow'}, size(MetadataTransitions, 1), 1);
MetadataTransitions.Bandwidth(MetadataTransitions.R_PeakBandwidth_Iota > SplitBandwidthValue) = {'Broad'};

BandwidthGroups = {'Narrow', 'Broad'};
BandwidthLabels = {'Narrow-band', 'Broad-band'};
Colors = chART.color_picker([1, size(PostREMBins, 1)+1], '', 'rainbow');

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% strict transitions into and out of REM by bandwidth

figure('Units','centimeters', 'Position',[0 0 18 20])
Grid = [numel(BandLabels), 4];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        Keep = strcmp(MetadataTransitions.Bandwidth, BandwidthGroups{GroupIdx});

        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], false, '', PlotProps);
        plot_group_average(PlotData.TransitionTime, squeeze(IntoByNight(Keep, BandIdx, :)), [0 0 0], PlotProps)
        title(['Into ', BandwidthLabels{GroupIdx}])
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        chART.sub_plot([], Grid, [BandIdx, GroupIdx+2], [], false, '', PlotProps);
        plot_group_average(PlotData.TransitionTime, squeeze(OutByNight(Keep, BandIdx, :)), [0 0 0], PlotProps)
        title(['Out ', BandwidthLabels{GroupIdx}])
    end
end

chART.save_figure('TransitionsIntoOutByBandwidth.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% stable out-of-rem transitions

figure('Units','centimeters', 'Position',[0 0 12 20])
Grid = [numel(BandLabels), numel(BandwidthGroups)];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        Keep = strcmp(MetadataTransitions.Bandwidth, BandwidthGroups{GroupIdx}) & StableMaskByNight;
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], false, '', PlotProps);
        plot_group_average(PlotData.TransitionTime, squeeze(StableOutByNight(Keep, BandIdx, :)), Colors(1, :), PlotProps)
        title(BandwidthLabels{GroupIdx})
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end
    end
end

chART.save_figure('StableTransitionsOutofREM_ByBandwidth.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% unstable out-of-rem transitions by rem proportion on the far side

figure('Units','centimeters', 'Position',[0 0 12 20])
Grid = [numel(BandLabels), numel(BandwidthGroups)];

for BandIdx = 1:numel(BandLabels)
    for GroupIdx = 1:numel(BandwidthGroups)
        Keep = strcmp(MetadataTransitions.Bandwidth, BandwidthGroups{GroupIdx});
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], false, '', PlotProps);
        hold on
        plot([0 0], [-inf inf], 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')

        for BinIdx = 2:size(PostREMBins, 1)
            Data = squeeze(OutByNightByBin(Keep, BandIdx, :, BinIdx));
            plot_group_average(PlotData.TransitionTime, Data, Colors(BinIdx, :), PlotProps, PostREMLabels{BinIdx})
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

chART.save_figure('UnstableTransitionsOutofREM_ByBandwidthAndREM.svg', ResultsFolder, PlotProps)


function TopChannelsByRecording = get_top_channels(MetadataTransitions, MetadataTopographies, CustomTopographies, StageIdxREM, nPeakChannels)

nRecordings = size(MetadataTransitions, 1);
nBands = size(CustomTopographies, 4);
TopChannelsByRecording = nan(nRecordings, nPeakChannels, nBands);

for RecordingIdx = 1:nRecordings
    Match = find(MetadataTopographies.SessionUnique == MetadataTransitions.SessionUnique(RecordingIdx), 1);
    if isempty(Match)
        continue
    end

    for BandIdx = 1:nBands
        Data = squeeze(CustomTopographies(Match, :, StageIdxREM, BandIdx));
        Valid = find(~isnan(Data));
        if isempty(Valid)
            continue
        end
        [~, Order] = sort(Data(Valid), 'descend');
        Top = Valid(Order(1:min(nPeakChannels, numel(Order))));
        TopChannelsByRecording(RecordingIdx, 1:numel(Top), BandIdx) = Top;
    end
end
end


function Reduced = reduce_transition_matrix(Transitions, TopChannelsByRecording)

nRecordings = size(Transitions, 1);
nBands = size(Transitions, 4);
nTime = size(Transitions, 3);

Reduced = nan(nRecordings, nBands, nTime);

for RecordingIdx = 1:nRecordings
    for BandIdx = 1:nBands
        Channels = squeeze(TopChannelsByRecording(RecordingIdx, :, BandIdx));
        Channels = Channels(~isnan(Channels));
        if isempty(Channels)
            Channels = 1:size(Transitions, 2);
        end

        Data = Transitions(RecordingIdx, Channels, :, BandIdx);
        Reduced(RecordingIdx, BandIdx, :) = squeeze(mean(Data, 2, 'omitnan'));
    end
end
end


function [ByNightByBin, StableMaskByNight, UnstableMaskByNight] = aggregate_outofrem_bins_by_night(TransitionsByBout, TransitionMetadata, Metadata, TopChannelsByRecording, PostREMBins)

nRecordings = size(Metadata, 1);
nBands = size(TransitionsByBout, 4);
nTime = size(TransitionsByBout, 3);
nBins = size(PostREMBins, 1);

ByNightByBin = nan(nRecordings, nBands, nTime, nBins);
StableMaskByNight = false(nRecordings, 1);
UnstableMaskByNight = false(nRecordings, 1);

if isempty(TransitionMetadata)
    return
end

for RecordingIdx = 1:nRecordings
    SessionID = Metadata.SessionUnique(RecordingIdx);
    StableMaskByNight(RecordingIdx) = any(TransitionMetadata.SessionUnique == SessionID & TransitionMetadata.Stable);
    UnstableMaskByNight(RecordingIdx) = any(TransitionMetadata.SessionUnique == SessionID & ~TransitionMetadata.Stable);

    for BinIdx = 1:nBins
        if BinIdx == 1
            Keep = TransitionMetadata.SessionUnique == SessionID & TransitionMetadata.Stable;
        else
            Keep = TransitionMetadata.SessionUnique == SessionID & ...
                TransitionMetadata.PostWindowREMPercent > PostREMBins(BinIdx, 1) & ...
                TransitionMetadata.PostWindowREMPercent <= PostREMBins(BinIdx, 2);
        end

        if ~any(Keep)
            continue
        end

        BoutIdx = find(Keep);
        Data = nan(numel(BoutIdx), nBands, nTime);

        for BoutRelIdx = 1:numel(BoutIdx)
            for BandIdx = 1:nBands
                Channels = squeeze(TopChannelsByRecording(RecordingIdx, :, BandIdx));
                Channels = Channels(~isnan(Channels));
                if isempty(Channels)
                    Channels = 1:size(TransitionsByBout, 2);
                end
                Transition = TransitionsByBout(BoutIdx(BoutRelIdx), Channels, :, BandIdx);
                Data(BoutRelIdx, BandIdx, :) = squeeze(mean(Transition, 2, 'omitnan'));
            end
        end

        ByNightByBin(RecordingIdx, :, :, BinIdx) = mean(Data, 1, 'omitnan');
    end
end
end


function plot_group_average(Time, Data, Color, PlotProps, Label)

if nargin < 5
    Label = '';
end

if isempty(Data)
    axis off
    return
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
