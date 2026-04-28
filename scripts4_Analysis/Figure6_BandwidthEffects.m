% Figure 6: iota power across sleep cycles, split by bandwidth (narrow vs
% broad). Shows cycle-by-cycle iota power vs cycle index, REM duration, and
% REM fragmentation; transitions into/out of REM by bandwidth; sigmoid-fitted
% transition onset times.
% Suppl: all bands and cycle variables; quality checks.
% Inputs: CyclePeriodicActivity.mat, Transitions.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

Variables = {'CycleIdx', 'REMDur', 'REMFragmentationIndex'};
VariableNames = {'Cycle', 'REM duration', 'REM bouts'};
XLabels = {'Cycle (#)', 'Duration (min)', 'bouts / min'};

SmoothEpochs = 10;
NaNThreshold = 0.7;
RMSEThreshold = 1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare cycle data

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData', 'Metadata')

CycleData = AllCycleData;

BW = CycleData.R_PeakBandwidth_Iota > SplitBandwidthValue;
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);

% jitter overlapping integer values for scatter visibility
CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) + 0.1;
CycleData.NREMBouts(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.NREMBouts(strcmp(CycleData.Bandwidth, 'Broad')) + 0.15;

%%% age-matched subset
Metadata(Metadata.R_PeakAmplitude_Iota < .2 | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];
MetadataUnique = unique_metadata(Metadata);
[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota > SplitBandwidthValue, false, 3);
CycleDataMatched = CycleData(ismember(CycleData.Participant, [MetadataBB.Participant; MetadataNB.Participant]), :);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', 'TransitionTime', 'UniqueMetadata', 'BandLabels')

TransitionMetadata = UniqueMetadata;
TransitionMetadata.Bandwidth = TransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

TransitionBandLabels = BandLabels;
KeepBands = ~ismember(TransitionBandLabels, {'Delta', 'Alpha', 'Gamma'});
TransitionsIntoREM = TransitionsIntoREM(:, KeepBands, :);
TransitionsOutofREM = TransitionsOutofREM(:, KeepBands, :);
TransitionBandLabels = TransitionBandLabels(KeepBands);

for BandIdx = 1:numel(TransitionBandLabels)
        BandName = TransitionBandLabels{BandIdx};

     MetadataRM = TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    RM = all(TransitionsIntoREM(:, BandIdx, :)==0, 3);
        RM = RM | MetadataRM;

    TransitionsIntoREM(RM, BandIdx, :) = nan;
    RM = all(TransitionsOutofREM(:, BandIdx, :)==0, 3);
        RM = RM | MetadataRM;

    TransitionsOutofREM(RM, BandIdx, :) = nan;
end

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, TransitionMetadata, 'Participant');
[TransitionsOutofREM, TransitionMetadata, ~] = average_by_metadata(TransitionsOutofREM, TransitionMetadata, 'Participant');

IotaIdx = find(strcmp(TransitionBandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(TransitionBandLabels, 'Beta'), 1);

%%% sigmoid parameterization
SmootherTransitionsIntoREM = movmean(TransitionsIntoREM, 5, 3, 'omitnan');
SmootherTransitionsOutofREM = movmean(TransitionsOutofREM, 5, 3, 'omitnan');

SigmoidsIntoREM = parameterize_transitions(SmootherTransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionTime, RMSEThreshold);
SigmoidsOutofREM = parameterize_transitions(SmootherTransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionTime, RMSEThreshold);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 6

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 5;
Grid = [3 3];
Type = 'CustomPower_Iota';

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.5);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);
BetaColor = select_band_colors({'Beta'});
Colors = [DullColor; Color];

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 20])

%%% A) all nights: iota power vs cycle variables, split by bandwidth
for VariableIdx = 1:numel(Variables)
    Letter = ''; if VariableIdx == 1; Letter = 'A'; end
    chART.sub_plot([], Grid, [1, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleData, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    axis tight
    legend off
    title(VariableNames{VariableIdx})
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('All nights', .28, .5, PlotProps)
        legend({'Broadband', 'Narrowband'})
    end
        xlabel(XLabels{VariableIdx})
end

%%% B) age-matched subset
for VariableIdx = 1:numel(Variables)
    Letter = ''; if VariableIdx == 1; Letter = 'B'; end
    chART.sub_plot([], Grid, [2, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleDataMatched, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    legend off
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('Age matched', .28, .5, PlotProps)
    end
    xlabel(XLabels{VariableIdx})
end

%%% C) transitions into and out of REM by bandwidth
Grid = [3 4];
TransitionYLim = [-1 1];

chART.sub_plot([], Grid, [3, 1], [], true, 'C', PlotProps);
hold on
plot([0 0], TransitionYLim, ':', 'Color',[.7 .7 .7], 'HandleVisibility','off')
Data = squeeze(TransitionsIntoREM(:, BetaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsIntoREM(~TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Data = squeeze(TransitionsIntoREM(TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', DullColor, 'LineWidth', 2, 'DisplayName', 'Broadband')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
ylabel('z-scored periodic power')
xlabel('Time (min)')
title('Into REM')
legend off

chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);
hold on
plot([0 0], TransitionYLim, ':', 'Color',[.7 .7 .7], 'HandleVisibility','off')
Data = squeeze(TransitionsOutofREM(:, BetaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsOutofREM(~TransitionMetadata.Bandwidth, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Data = squeeze(TransitionsOutofREM(TransitionMetadata.Bandwidth, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', DullColor, 'LineWidth', 2, 'DisplayName', 'Broadband')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
xlabel('Time (min)')
title('Out of REM')
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])

%%% D) sigmoid onset times
Colors = [BetaColor; DullColor; Color];

chART.sub_plot([], Grid, [3, 3], [], true, 'D', PlotProps);
plot_violins(SigmoidsIntoREM, TransitionMetadata, Colors, PlotProps, Parameters)
ylabel('Onset (min)')
title('Into REM')


chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
plot_violins(SigmoidsOutofREM, TransitionMetadata, Colors, PlotProps, Parameters)
ylabel('Outset (min)')
title('Out of REM')

chART.save_figure('Figure6_BandwidthEffects.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl: all bands and cycle variables

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 15;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 20;
Type = 'CustomPower_';
Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 25])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)
        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
        plot_scatterplot_band(AllCycleData, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], ...
            ['R_PeakAmplitude_', BandLabels{BandIdx}], 'Age', PlotProps, Parameters.IotaThresholds, [10 60])
        axis tight
        colormap(PlotProps.Color.Maps.Rainbow)
        if VariableIdx == 1; chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps); end
        if BandIdx == 1
            title(Variables{VariableIdx})
        elseif BandIdx == numel(BandLabels)
            xlabel(XLabels{VariableIdx})
        end
    end
end
chART.save_figure('SupplFig6_AllBandCycleEffects.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Quality check: bandwidth distribution by amplitude

PlotProps = Parameters.PlotProps.Manuscript;
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width/2 6]); hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota < AmplitudeThreshold), 1:22, 'EdgeColor', 'none', 'FaceColor', [.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota > AmplitudeThreshold), 1:22, 'EdgeColor', 'none', 'FaceColor', chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10])


%% Quality check: transitions by frequency (kids only)

PlotProps = Parameters.PlotProps.Manuscript;
TransitionYLim = [-1.1 .5];
Color = select_band_colors({'Iota'});
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);
BetaColor = select_band_colors({'Beta'});

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 10])
Grid = [1 2];

chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsIntoREM(:, BetaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota<28;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'slow')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota>30;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
ylabel('z-scored periodic power')
xlabel('Time (min)')
title('Into REM')
legend
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsOutofREM(:, BetaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota<30;
Data = squeeze(TransitionsOutofREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota>30;
Data = squeeze(TransitionsOutofREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
xlabel('Time (min)')
title('Out of REM')
legend off


