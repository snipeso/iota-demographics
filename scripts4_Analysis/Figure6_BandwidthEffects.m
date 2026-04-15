clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
CacheDir = Paths.Cache;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

PlotProps = Parameters.PlotProps.Manuscript;

Variables = {'CycleIdx', 'REMDur', 'nREMbouts'};
XLabels = {'Cycle (#)', 'Duration (min)', 'REM bouts (#)'}


%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')

AllCycleData = CycleData;

% CycleData(CycleData.R_PeakFrequency_Iota<26, :) = [];
% CycleData(CycleData.R_PeakAmplitude_Iota < .2, :) = []; % based on corr between sessions
% CycleData(CycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = []; % based on corr between sessions

BW = CycleData.R_PeakBandwidth_Iota > SplitBandwidthValue; % based on distribution
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);

CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) + 0.1;
CycleData.nREMbouts(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.nREMbouts(strcmp(CycleData.Bandwidth, 'Broad')) + 0.15;

% match participants
Metadata(Metadata.R_PeakAmplitude_Iota<.2 | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];

% Metadata(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];
MetadataUnique = unique_metadata(Metadata);
[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota>SplitBandwidthValue, false, 3);
CycleDataMatched = CycleData(ismember(CycleData.Participant, [MetadataBB.Participant; MetadataNB.Participant]), :);


%%% load transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'TransitionTime', 'Metadata', 'BandLabels')

TransitionTimeMinutes = TransitionTime / 60;
TransitionMetadata = Metadata;
TransitionMetadata.Bandwidth = TransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

TransitionBandLabels = BandLabels;
KeepBands = ~ismember(TransitionBandLabels, {'Delta', 'Gamma'});
TransitionsIntoREM = TransitionsIntoREM(:, KeepBands, :);
TransitionsOutofREM = TransitionsOutofREM(:, KeepBands, :);
TransitionBandLabels = TransitionBandLabels(KeepBands);

for BandIdx = 1:numel(TransitionBandLabels)
    LowAmp = TransitionMetadata.(['R_PeakAmplitude_', TransitionBandLabels{BandIdx}]) < AmplitudeThreshold;
    TransitionsIntoREM(LowAmp, BandIdx, :) = nan;
    TransitionsOutofREM(LowAmp, BandIdx, :) = nan;
end

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, TransitionMetadata, 'Participant');
[TransitionsOutofREM, TransitionMetadata, ~] = average_by_metadata(TransitionsOutofREM, TransitionMetadata, 'Participant');
TransitionsIntoREM = movmean(TransitionsIntoREM, 10, 3, 'omitnan');
TransitionsOutofREM = movmean(TransitionsOutofREM, 10, 3, 'omitnan');
IotaIdx = find(strcmp(TransitionBandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(TransitionBandLabels, 'Beta'), 1);


SmoothEpochs = 5;
SmootherTransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
SmootherTransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');


RMSEThreshold = 1;
SigmoidsIntoREM = parameterize_transitions(SmootherTransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionTimeMinutes, RMSEThreshold);
SigmoidsOutofREM = parameterize_transitions(SmootherTransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionTimeMinutes, RMSEThreshold);

%% Figure 6: cycle effects split by bandwidth

Grid = [3 3];

PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

%%% A: Whole dataset, split by
Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.5);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Colors = [DullColor; Color];
Type = 'CustomPower_Iota';
BetaColor = select_band_colors({'Beta'});

figure('Units', 'centimeters', 'Position', [0 0 24 20])

for VariableIdx = 1:numel(Variables)
    if VariableIdx == 1
        Letter ='A';
    else
        Letter   = '';
    end
    chART.sub_plot([], Grid, [1, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleData, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    legend off
    title(Variables{VariableIdx})
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('All nights', .28, .5, PlotProps)
    end
end
legend({'Broadband', 'Narrowband'})


%%% B: age-matched

for VariableIdx = 1:numel(Variables)
    if VariableIdx == 1
        Letter ='B';
    else
        Letter = '';
    end
    chART.sub_plot([], Grid, [2, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleDataMatched, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    legend off
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('Age matched', .28, .5, PlotProps)
    end
end

Grid = [3 4];

%%% C: transitions
chART.sub_plot([], Grid, [3, 1], [], true, 'C', PlotProps);
hold on
Data = squeeze(TransitionsIntoREM(:, BetaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsIntoREM(~TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Data = squeeze(TransitionsIntoREM(TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', DullColor, 'LineWidth', 2, 'DisplayName', 'Broadband')
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim([-1.1 .5])
ylabel('z-scored periodic power')
xlabel('Time (min)')
title('Into REM')
legend
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])


chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsOutofREM(:, BetaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsOutofREM(~TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Data = squeeze(TransitionsOutofREM(TransitionMetadata.Bandwidth, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', DullColor, 'LineWidth', 2, 'DisplayName', 'Broadband')
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim([-1.1 .5])
xlabel('Time (min)')
title('Out of REM')
legend off


%%% D: parametrizing transition

Colors = [BetaColor; DullColor; Color];

chART.sub_plot([], Grid, [3, 3], [], true, 'D', PlotProps);
plot_violins(SigmoidsIntoREM, TransitionMetadata, Colors, PlotProps, Parameters)
ylabel('Onset (min)')

chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
plot_violins(SigmoidsOutofREM, TransitionMetadata, Colors, PlotProps, Parameters)
ylabel('Outset (min)')



chART.save_figure('Figure6_BandwidthEffects.tif', ResultsFolder, PlotProps)


%% Suppl figure all bands and cycles



PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 15;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;
Type = 'CustomPower_';

Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 20 25])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)

        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
        plot_scatterplot_band(AllCycleData, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], ...
            ['R_PeakAmplitude_', BandLabels{BandIdx}], 'Age', PlotProps, Parameters.IotaThresholds, [10 60])


        axis tight
        colormap(PlotProps.Color.Maps.Rainbow)
        % xlabel(Variables{VariableIdx})
        if VariableIdx ==1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        if BandIdx == 1
            title(Variables{VariableIdx})
        elseif BandIdx ==numel(BandLabels)
            xlabel(XLabels{VariableIdx})
        end
    end
end
chART.save_figure('SupplFig6_AllBandCycleEffects.tif', ResultsFolder, PlotProps)



%% quality check figure (eventually incporate?)


% check bandwidths
figure('Units','centimeters','Position',[0 0 7 6]);hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',[.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10])

%% quality check 




figure('Units','centimeters','Position',[0 0 20 10])
Grid = [1 2];
chART.sub_plot([], Grid, [1, 1], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsIntoREM(:, BetaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsIntoREM(TransitionMetadata.Age < 20 & TransitionMetadata.R_PeakFrequency_Iota < 28, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'slow')
Data = squeeze(TransitionsIntoREM(TransitionMetadata.Age < 20 & TransitionMetadata.R_PeakFrequency_Iota > 30, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim([-1.1 .5])
ylabel('z-scored periodic power')
xlabel('Time (min)')
title('Into REM')
legend
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])


chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsOutofREM(:, BetaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Data = squeeze(TransitionsOutofREM(TransitionMetadata.Age < 20 & TransitionMetadata.R_PeakFrequency_Iota < 30, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Data = squeeze(TransitionsOutofREM(TransitionMetadata.Age < 20 & TransitionMetadata.R_PeakFrequency_Iota > 30, IotaIdx, :));
plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim([-1.1 .5])
xlabel('Time (min)')
title('Out of REM')
legend off



function plot_violins(Sigmoids, Metadata, Colors, PlotProps, Parameters)


YLims = [-5 4];
BetaOnsets = squeeze(Sigmoids(:, 1, 3));
BroadbandOnsets = squeeze(Sigmoids(Metadata.Bandwidth, 2, 3));
NarrowbandOnsets = squeeze(Sigmoids(~Metadata.Bandwidth, 2, 3));
chART.external.violin(BetaOnsets, 'x', [1 0], 'facecolor', Colors(1, :), 'edgecolor', 'none', 'mc', [], 'medc', Colors(1, :), 'plotlegend', false);
chART.external.violin(BroadbandOnsets, 'x', [2 0], 'facecolor', Colors(2, :), 'edgecolor', 'none', 'mc', [], 'medc', Colors(2, :),  'plotlegend', false);
chART.external.violin(NarrowbandOnsets, 'x', [3 0], 'facecolor', Colors(3, :), 'edgecolor', 'none', 'mc', [], 'medc',Colors(3, :),  'plotlegend', false);
xlim([.5 3.5])
chART.set_axis_properties(PlotProps)
box off

StatsBetavBroad = paired_ttest(BetaOnsets(Metadata.Bandwidth), BroadbandOnsets, Parameters.Stats);
StatsBetavNarrow = paired_ttest(BetaOnsets(~Metadata.Bandwidth), NarrowbandOnsets, Parameters.Stats);
StatsBroadvNarrow = unpaired_ttest(BroadbandOnsets, NarrowbandOnsets, Parameters.Stats);
set(gca,'Units','centimeters')

p_values = [StatsBetavBroad.p; StatsBroadvNarrow.p; StatsBetavNarrow.p];
X = [1 2; 2 3; 1 3];
xticks([1:3])
xticklabels({'Beta', 'Iota BB', 'Iota NB'})

plot_stars(p_values, X, PlotProps, YLims)

end