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

AmplitudeThreshold = Parameters.AmplitudeThreshold;
AmplitudeThreshold = 0.1;
SplitBandwidthValue = Parameters.SplitBandwidthValue;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

Variables = {'CycleIdx', 'REMDur', 'REMFragmentationIndex'};
VariableNames = {'Cycle', 'REM duration', 'REM bouts'};
XLabels = {'Cycle (#)', 'Duration (min)', 'bouts / min'};

SmoothEpochs = 10;
NaNThreshold = 0.7;
RMSEThreshold = 1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare cycle data

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData', 'Metadata')
[Metadata, MetadataUnique_OG] = adjust_metadata(Metadata, false);
[AllCycleData] = adjust_metadata(AllCycleData, false);

% jitter overlapping integer values for scatter visibility
AllCycleData.CycleIdx(AllCycleData.Bandwidth==1) = AllCycleData.CycleIdx(AllCycleData.Bandwidth==1) + 0.1;
AllCycleData.NREMBouts(AllCycleData.Bandwidth==1) = AllCycleData.NREMBouts(AllCycleData.Bandwidth==1) + 0.15;
AllCycleData.CustomPower_Iota(AllCycleData.R_PeakAmplitude_Iota < AmplitudeThreshold) = nan;

%%% age-matched subset
% MetadataUnique = MetadataUnique(MetadataUnique.Age > 15 & MetadataUnique.Age < 40, :); % TODO: check if this really makes sense to do
MetadataUnique = MetadataUnique_OG;
MetadataUnique(isnan(MetadataUnique.Bandwidth), :) = [];
MetadataUnique(MetadataUnique.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = [];
[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.Bandwidth==1, false, 1);
CycleDataMatched = AllCycleData(ismember(AllCycleData.Participant, [MetadataBB.Participant; MetadataNB.Participant]), :);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', 'TransitionTime', 'UniqueMetadata', 'BandLabels')

TransitionMetadata = adjust_metadata(UniqueMetadata, false, SplitBandwidthValue);


for BandIdx = 1:numel(BandLabels)
    BandName = BandLabels{BandIdx};

    MetadataRM = TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    RM = all(TransitionsIntoREM(:, BandIdx, :)==0, 3);
    RM = RM | MetadataRM;

    TransitionsIntoREM(RM, BandIdx, :) = nan;
    RM = all(TransitionsOutofREM(:, BandIdx, :)==0, 3);
    RM = RM | MetadataRM;

    TransitionsOutofREM(RM, BandIdx, :) = nan;
end

IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);

%%% sigmoid parameterization
SmootherTransitionsIntoREM = movmean(TransitionsIntoREM, 5, 3, 'omitnan');
SmootherTransitionsOutofREM = movmean(TransitionsOutofREM, 5, 3, 'omitnan');

[SigmoidsIntoREM, ModelsIntoREM] = parameterize_transitions(SmootherTransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionsIntoREM(:, [BetaIdx, IotaIdx], :), TransitionTime, RMSEThreshold, 'increase');
[SigmoidsOutofREM, ModelsOutofREM] = parameterize_transitions(SmootherTransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionsOutofREM(:, [BetaIdx, IotaIdx], :), TransitionTime, RMSEThreshold, 'decrease');
clc

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 6

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 5;
Grid = [4 3];
Type = 'CustomPower_Iota';

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.5);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);
BetaColor = select_band_colors({'Beta'});
Colors = [DullColor; Color];

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 27])

%%% A) all nights: iota power vs cycle variables, split by bandwidth
for VariableIdx = 1:numel(Variables)
    Letter = ''; if VariableIdx == 1; Letter = 'A'; end
    chART.sub_plot([], Grid, [1, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(AllCycleData, Variables{VariableIdx}, Type, PlotProps, 'BandwidthLabels', false, Colors)
    axis tight
    legend off
    title(VariableNames{VariableIdx})
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('All nights', .25, .5, PlotProps)
        legend({'Broadband', 'Narrowband'})
    end
    xlabel(XLabels{VariableIdx})
end

%%% B) age-matched subset
for VariableIdx = 1:numel(Variables)
    Letter = ''; if VariableIdx == 1; Letter = 'B'; end
    chART.sub_plot([], Grid, [2, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleDataMatched, Variables{VariableIdx}, Type, PlotProps, 'BandwidthLabels', false, Colors)
    legend off
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('Age matched', .25, .5, PlotProps)
    end
    xlabel(XLabels{VariableIdx})
end

%%% C) transitions into and out of REM by bandwidth
Grid = [4 4];
TransitionYLim = [-1.5 1.5];

chART.sub_plot([], Grid, [3, 1], [], true, 'C', PlotProps);
hold on
plot([3 70], [0 0], ':', 'Color',[.5 .5 .5], 'HandleVisibility','off')
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:, 1, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Beta, [1 40]), 'filled', 'MarkerFaceColor', select_band_colors({'Beta'}), 'MarkerFaceAlpha',.3)
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:, 2, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Iota, [1 40]), 'filled', 'MarkerFaceColor', select_band_colors({'Iota'}), 'MarkerFaceAlpha',.8)
chART.set_axis_properties(PlotProps)
h = lsline; h(1).Color = select_band_colors({'Iota'}); h(2).Color = chART.utils.dull_colors(select_band_colors({'Beta'}), Parameters.DullFactor);
ylabel('Onset (min)')
h(1).LineWidth = 2;
h(2).LineWidth = 2;
xlim([3 70])
xlabel('Age (y)')
title('Into REM')
ylim([-4 4])

chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);
hold on
plot([3 70], [0 0], ':', 'Color',[.5 .5 .5], 'HandleVisibility','off')
scatter(TransitionMetadata.Age, SigmoidsOutofREM(:, 1, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Beta, [1 40]), 'filled', 'MarkerFaceColor', select_band_colors({'Beta'}), 'MarkerFaceAlpha',.3)
scatter(TransitionMetadata.Age, SigmoidsOutofREM(:, 2, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Iota, [1 40]), 'filled', 'MarkerFaceColor', select_band_colors({'Iota'}), 'MarkerFaceAlpha',.8)
chART.set_axis_properties(PlotProps)
h = lsline; h(1).Color = select_band_colors({'Iota'}); h(2).Color = chART.utils.dull_colors(select_band_colors({'Beta'}), Parameters.DullFactor);
ylabel('Ofset (min)')
h(1).LineWidth = 2;
h(2).LineWidth = 2;
xlim([3 70])
xlabel('Age (y)')
legend({'Beta', 'Iota'})
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])
title('Out of REM')
ylim([-4 4])


%%% D) sigmoid onset times
Colors = [BetaColor; DullColor; Color];

Matched = ismember(TransitionMetadata.Participant,  [MetadataBB.Participant; MetadataNB.Participant]);

chART.sub_plot([], Grid, [3, 3], [], true, 'D', PlotProps);
plot_violins(SigmoidsIntoREM(Matched, :, :), TransitionMetadata(Matched, :), Colors, PlotProps, Parameters)
ylabel('Onset (min)')
title('Into REM')


chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
plot_violins(SigmoidsOutofREM(Matched, :, :), TransitionMetadata(Matched, :), Colors, PlotProps, Parameters)
ylabel('Outset (min)')
title('Out of REM')

%%% E) BB vs NB: peak properties and sex
REMSummary = groupsummary(CycleDataMatched(:, {'Participant', 'REMDur'}), 'Participant', 'mean', 'REMDur');
REMDurBB = REMSummary.mean_REMDur(ismember(REMSummary.Participant, MetadataBB.Participant));
REMDurNB = REMSummary.mean_REMDur(ismember(REMSummary.Participant, MetadataNB.Participant));
ColorsE = [DullColor; Color];

chART.sub_plot([], Grid, [4, 1], [], true, 'E', PlotProps);
plot_two_violins(MetadataBB.R_PeakFrequency_Iota, MetadataNB.R_PeakFrequency_Iota, ColorsE, PlotProps, Parameters)
ylabel('Frequency (Hz)')
title('Iota frequency')

chART.sub_plot([], Grid, [4, 2], [], true, '', PlotProps);
plot_two_violins(MetadataBB.R_PeakAmplitude_Iota, MetadataNB.R_PeakAmplitude_Iota, ColorsE, PlotProps, Parameters)
ylabel('Periodic power (pp)')
title('Iota amplitude')

chART.sub_plot([], Grid, [4, 3], [], true, '', PlotProps);
plot_two_violins(REMDurBB, REMDurNB, ColorsE, PlotProps, Parameters)
ylabel('Duration (min)')
title('REM duration')

chART.sub_plot([], Grid, [4, 4], [], true, '', PlotProps);
nBB = height(MetadataBB); nNB = height(MetadataNB);
SexData = 100 * [nnz(strcmp(MetadataBB.Sex, 'f'))/nBB, nnz(strcmp(MetadataBB.Sex, 'm'))/nBB; ...
                 nnz(strcmp(MetadataNB.Sex, 'f'))/nNB, nnz(strcmp(MetadataNB.Sex, 'm'))/nNB];
SexColors = [chART.color_picker(1, '', 'green'); chART.color_picker(1, '', 'yellow')];
chART.plot.stacked_bars(SexData, {'Broad', 'Narrow'}, [0 100], {'Female', 'Male'}, PlotProps, SexColors)
ylabel('Proportion (%)')
title('Sex')

chART.save_figure('Figure6_BandwidthEffects.tif', MainResultsFolder, PlotProps)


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
chART.save_figure('SupplFig6_AllBandCycleEffects.tif', SupplResultsFolder, PlotProps)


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
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota<28;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'slow')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota>30;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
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



%% Age effect of beta and iota onset relative to REM

PlotProps = Parameters.PlotProps.Manuscript;

figure('Units','centimeters','Position',[0 0 20 10])
hold on
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:, 1, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Beta, [2 50]), 'filled', 'MarkerFaceColor', select_band_colors({'Beta'}), 'MarkerFaceAlpha',.4)
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:, 2, 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Iota, [2 50]), 'filled', 'MarkerFaceColor', select_band_colors({'Iota'}), 'MarkerFaceAlpha',.8)
chART.set_axis_properties(PlotProps)
h = lsline; h(1).Color = select_band_colors({'Iota'}); h(2).Color = chART.utils.dull_colors(select_band_colors({'Beta'}), Parameters.DullFactor);
ylabel('Onset (min)')
h(1).LineWidth = 2;
h(2).LineWidth = 2;
xlim([3 70])
xlabel('Age (y)')

% ClaudeTODO, make this into a figure like panel B-D in Figure5, but in the
% same plot, first do it for beta, then for iota. the color limits should
% be 20-40


%% age effect of iota increasing with time
[r, p] = corr(Metadata.Age(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), Metadata.Trend_Iota(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), 'rows', 'complete')
% CLAUDETODO, make this into a figure, like panel B-D in Figure5_AgeEffects,
% comparing age against Trend_Iota


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Functions

function plot_two_violins(DataBB, DataNB, Colors, PlotProps, Parameters)
ValidBB = DataBB(isfinite(DataBB));
ValidNB = DataNB(isfinite(DataNB));
AllData = [ValidBB; ValidNB];
% YLim = [min(AllData) - 0.05*range(AllData), max(AllData) + 0.15*range(AllData)];

chART.external.violin(DataBB, 'x', [1 0], 'facecolor', Colors(1,:), 'edgecolor', 'none', 'mc', [], 'medc', Colors(1,:), 'plotlegend', false);
chART.external.violin(DataNB, 'x', [2 0], 'facecolor', Colors(2,:), 'edgecolor', 'none', 'mc', [], 'medc', Colors(2,:), 'plotlegend', false);
xlim([0.5 2.5])
xticks([1 2])
xticklabels({'Broad', 'Narrow'})
% ylim(YLim)
YLim = ylim;
chART.set_axis_properties(PlotProps)
box off

Stats = unpaired_ttest(ValidBB, ValidNB, Parameters.Stats);
set(gca, 'Units', 'centimeters')
plot_stars(Stats.p, [1 2], PlotProps, YLim)
end
