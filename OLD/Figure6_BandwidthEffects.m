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
SplitBandwidthValue = Parameters.SplitBandwidthValue;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

Variables = {'CycleIdx', 'REMDur', 'REMFragmentationIndex'};
VariableNames = {'Cycle', 'REM duration', 'REM bouts'};
XLabels = {'Cycle (#)', 'Duration (min)', 'bouts / min'};

SmoothEpochs = 10;
NaNThreshold = 0.7;

%%% example recordings for the cycle-by-cycle burst panel (row 5)
% Filenames must match those saved by Analysis7 in Cache/BurstDetection/.
% Channels is a numeric vector of EGI labels for the few frontal channels
% to display; TimeRange is in seconds within the cached EEGSnippet.
Example1 = struct('Filename', 'P188_EPISL_Session2', 'Channels', [11 5 6 12 13], 'TimeRange', [0 5]);
Example2 = struct('Filename', 'ercp1214_ercp_Session1', 'Channels', [11 5 6 12 13], 'TimeRange', [0 5]);

YGap = 20; % vertical spacing between EEG traces

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare cycle data

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData', 'Metadata')
[Metadata, MetadataUnique_OG] = adjust_metadata(Metadata);
[AllCycleData] = adjust_metadata(AllCycleData);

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
%%% Load transition sigmoid results from cache

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'TransitionMetadata', 'TransitionTime', 'BandLabels')
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 6

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 5;
Grid = [5 3];
Type = 'CustomPower_Iota';

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.5);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);
BetaColor = select_band_colors({'Beta'});
Colors = [DullColor; Color];

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 33])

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
        set(legend, 'FontSize', PlotProps.Text.LegendSize)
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

%%% D) sigmoid onset times
Grid = [5 4];
Colors = [BetaColor; DullColor; Color];

Matched = ismember(TransitionMetadata.Participant,  [MetadataBB.Participant; MetadataNB.Participant]);

chART.sub_plot([], Grid, [3, 3], [], true, 'D', PlotProps);
plot_transition_onsets(SigmoidsIntoREM(Matched, :, :), TransitionMetadata(Matched, :), Colors, PlotProps, Parameters, BandLabels)
ylabel('Onset (min)')
title('Into REM')


chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
plot_transition_onsets(SigmoidsOutofREM(Matched, :, :), TransitionMetadata(Matched, :), Colors, PlotProps, Parameters, BandLabels)
ylabel('Outset (min)')
title('Out of REM')

%%% E) BB vs NB: peak properties and sex
Grid = [5 6];
REMSummary = groupsummary(CycleDataMatched(:, {'Participant', 'REMDur'}), 'Participant', 'mean', 'REMDur');
REMDurBB = REMSummary.mean_REMDur(ismember(REMSummary.Participant, MetadataBB.Participant));
REMDurNB = REMSummary.mean_REMDur(ismember(REMSummary.Participant, MetadataNB.Participant));
ColorsE = [DullColor; Color];

chART.sub_plot([], Grid, [4, 1], [], true, 'E', PlotProps);
plot_bandwidth_groups(MetadataBB.R_PeakFrequency_Iota, MetadataNB.R_PeakFrequency_Iota, ColorsE, PlotProps, Parameters)
ylabel('Frequency (Hz)')
title('Iota frequency')

chART.sub_plot([], Grid, [4, 2], [], true, '', PlotProps);
plot_bandwidth_groups(MetadataBB.R_PeakAmplitude_Iota, MetadataNB.R_PeakAmplitude_Iota, ColorsE, PlotProps, Parameters)
ylabel('Periodic power (pp)')
title('Iota amplitude')

chART.sub_plot([], Grid, [4, 3], [], true, '', PlotProps);
plot_bandwidth_groups(MetadataBB.R_PeakBandwidth_Beta, MetadataNB.R_PeakBandwidth_Beta, ColorsE, PlotProps, Parameters)
ylabel('Bandwidth (Hz)')
title('Beta bandwidth')

chART.sub_plot([], Grid, [4, 4], [], true, '', PlotProps);
plot_bandwidth_groups(REMDurBB, REMDurNB, ColorsE, PlotProps, Parameters)
ylabel('Duration (min)')
title('REM duration')

chART.sub_plot([], Grid, [4, 5], [], true, '', PlotProps);
nBB = height(MetadataBB); nNB = height(MetadataNB);
SexData = 100 * [nnz(strcmp(MetadataBB.Sex, 'f'))/nBB, nnz(strcmp(MetadataBB.Sex, 'm'))/nBB; ...
                 nnz(strcmp(MetadataNB.Sex, 'f'))/nNB, nnz(strcmp(MetadataNB.Sex, 'm'))/nNB];
SexColors = [chART.color_picker(1, '', 'green'); chART.color_picker(1, '', 'yellow')];
chART.plot.stacked_bars(SexData, {'Broad', 'Narrow'}, [0 100], {'Female', 'Male'}, PlotProps, SexColors)
ylabel('Proportion (%)')
title('Sex')

%%% KISPI vs NIN proportion in matched BB vs NB groups
chART.sub_plot([], Grid, [4, 6], [], true, '', PlotProps);
LabData = 100 * [nnz(strcmp(MetadataBB.Lab, 'KISPI'))/nBB, nnz(strcmp(MetadataBB.Lab, 'NIN'))/nBB; ...
                 nnz(strcmp(MetadataNB.Lab, 'KISPI'))/nNB, nnz(strcmp(MetadataNB.Lab, 'NIN'))/nNB];
% match colors from SupplFig3-1 datasets: KISPI = darkest gray, NIN = dark gray (Zurich vs Amsterdam HC bars)
LabColors = [0.4 .4 .4; .2 .2 .2];
chART.plot.stacked_bars(LabData, {'Broad', 'Narrow'}, [0 100], {'Zurich (KISPI)', 'Amsterdam (NIN)'}, PlotProps, LabColors)
ylabel('Proportion (%)')
title('Lab')

%%% F) cycle-by-cycle burst examples
Grid = [5 6];
BurstDir = fullfile(CacheDir, 'BurstDetection');
BandLabels = {'Iota1', 'Iota2', 'Iota3', 'Iota4', 'Iota5'};
BurstColors = chART.color_picker(numel(BandLabels), '', 'pink');

plot_burst_example(Example1, BurstDir, BandLabels, BurstColors, YGap, Grid, [5, 1], 'F', PlotProps)
plot_burst_example(Example2, BurstDir, BandLabels, BurstColors, YGap, Grid, [5, 4], '', PlotProps)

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
            ['R_PeakAmplitude_', BandLabels{BandIdx}], 'Age', PlotProps, Parameters.IotaThresholds, [10 60], 'cycles')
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
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 6])

chART.sub_plot([], [1 2], [1, 1], [], true, 'A', PlotProps);
hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota < AmplitudeThreshold), 1:22, 'EdgeColor', 'none', 'FaceColor', [.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota > AmplitudeThreshold), 1:22, 'EdgeColor', 'none', 'FaceColor', chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
ylabel('# recordings')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
title('All ages')

%%% 20-30 y.o. bandwidth distribution, split by peak amplitude (Figure3 pink shades)
PinkShades = flip(chART.color_picker([1, 2], '', 'pink'));
AgeMask = Metadata.Age >= 20 & Metadata.Age < 30;

chART.sub_plot([], [1 2], [1, 2], [], true, 'B', PlotProps);
hold on
histogram(Metadata.R_PeakBandwidth_Iota(AgeMask & Metadata.R_PeakAmplitude_Iota < 0.3), 1:22, 'EdgeColor', 'none', 'FaceColor', PinkShades(1, :))
histogram(Metadata.R_PeakBandwidth_Iota(AgeMask & Metadata.R_PeakAmplitude_Iota > 0.3), 1:22, 'EdgeColor', 'none', 'FaceColor', PinkShades(2, :))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
ylabel('# recordings')
legend({'< 0.3 pp', '> 0.3 pp'})
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
title('20-30 y.o.')


%% Quality check: transitions by frequency (kids only)

%%% load and filter raw transitions (needed only for this quality check)
load(fullfile(CacheDir, 'Transitions.mat'), 'TransitionsIntoREM', 'TransitionsOutofREM')
for BandIdx = 1:numel(BandLabels)
    BandName = BandLabels{BandIdx};
    MetadataRM = TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    RM = all(TransitionsIntoREM(:, BandIdx, :)==0, 3) | MetadataRM;
    TransitionsIntoREM(RM, BandIdx, :) = nan;
    RM = all(TransitionsOutofREM(:, BandIdx, :)==0, 3) | MetadataRM;
    TransitionsOutofREM(RM, BandIdx, :) = nan;
end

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
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota<28;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'slow')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota>30;
Data = squeeze(TransitionsIntoREM(Mask, IotaIdx, :));
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
ylabel('z-scored periodic power')
xlabel('Time (min)')
title('Into REM')
legend
set(legend, 'location', 'southeast', 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

chART.sub_plot([], Grid, [1, 2], [], true, '', PlotProps);
hold on
Data = squeeze(TransitionsOutofREM(:, BetaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', BetaColor, 'LineWidth', 2, 'DisplayName', 'Beta')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota<30;
Data = squeeze(TransitionsOutofREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', Color, 'LineWidth', 2, 'DisplayName', 'Narrowband')
Mask = TransitionMetadata.Age<20 & TransitionMetadata.R_PeakFrequency_Iota>30;
Data = squeeze(TransitionsOutofREM(Mask, IotaIdx, :));
if isvector(Data); Data = reshape(Data, 1, []); end
plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth', 2, 'DisplayName', 'fast')
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(TransitionYLim)
xlabel('Time (min)')
title('Out of REM')
legend off



%% Age effect of beta and iota sigmoid onset (Fig5 B-D style)

PlotProps = Parameters.PlotProps.Manuscript;
SizeThresholds = [-inf 0.3 inf];
SigmoidCLim = [20 40];

OnsetTable = TransitionMetadata;
OnsetTable.OnsetIntoREM_Beta  = SigmoidsIntoREM(:, BetaIdx, 3);
OnsetTable.OnsetIntoREM_Iota  = SigmoidsIntoREM(:, IotaIdx, 3);
OnsetTable.OnsetOutofREM_Beta = SigmoidsOutofREM(:, BetaIdx, 3);
OnsetTable.OnsetOutofREM_Iota = SigmoidsOutofREM(:, IotaIdx, 3);

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 10])
Grid = [1 4];

chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
plot_scatterplot_band(OnsetTable, 'Age', 'OnsetIntoREM_Beta', ...
    'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta', PlotProps, SizeThresholds, SigmoidCLim)
xlim([3 70])
xlabel('Age (y)'); ylabel('Onset (min)')
title('Beta - Into REM')

chART.sub_plot([], Grid, [1, 2], [], true, 'B', PlotProps);
plot_scatterplot_band(OnsetTable, 'Age', 'OnsetIntoREM_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, SigmoidCLim)
xlim([3 70])
xlabel('Age (y)'); ylabel('Onset (min)')
title('Iota - Into REM')

chART.sub_plot([], Grid, [1, 3], [], true, 'C', PlotProps);
plot_scatterplot_band(OnsetTable, 'Age', 'OnsetOutofREM_Beta', ...
    'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta', PlotProps, SizeThresholds, SigmoidCLim)
xlim([3 70])
xlabel('Age (y)'); ylabel('Offset (min)')
title('Beta - Out of REM')

chART.sub_plot([], Grid, [1, 4], [], true, 'D', PlotProps);
plot_scatterplot_band(OnsetTable, 'Age', 'OnsetOutofREM_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, SigmoidCLim)
xlim([3 70])
xlabel('Age (y)'); ylabel('Offset (min)')
title('Iota - Out of REM')


%% Age vs Trend_Iota (Fig5 B-D style)

PlotProps = Parameters.PlotProps.Manuscript;
TrendCLim = [20 40];
TrendData = Metadata(Metadata.R_PeakAmplitude_Iota > AmplitudeThreshold, :);

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width/3 7])
chART.sub_plot([], [1 1], [1, 1], [], true, '', PlotProps);
plot_scatterplot_band(TrendData, 'Age', 'Trend_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, TrendCLim, 'Nr')
xlim([3 70])
xlabel('Age (y)'); ylabel('Iota trend (pp/h)')
title('Iota power trend vs age')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Functions

function plot_transition_onsets(Sigmoids, Metadata, Colors, PlotProps, Parameters, BandLabels)
% Panel D wrapper: extracts Beta/Iota onset times split by bandwidth, hands
% them to plot_multiple_distributions, and overlays the paired/unpaired
% t-tests. Sigmoids is [nParticipants x nBands x nParams]; param 3 is onset.

YLims = [-5 4];
ParamIdx = 3;
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);

BB = Metadata.Bandwidth == 1;
NB = Metadata.Bandwidth == 0;

BetaOnsets       = squeeze(Sigmoids(:,  BetaIdx, ParamIdx));
BroadbandOnsets  = squeeze(Sigmoids(BB, IotaIdx, ParamIdx));
NarrowbandOnsets = squeeze(Sigmoids(NB, IotaIdx, ParamIdx));

plot_multiple_distributions({BetaOnsets, BroadbandOnsets, NarrowbandOnsets}, ...
    {'Beta', 'Iota BB', 'Iota NB'}, Colors, PlotProps, 100, 20)

StatsBetavBroad   = paired_ttest(BetaOnsets(BB), BroadbandOnsets,  Parameters.Stats);
StatsBetavNarrow  = paired_ttest(BetaOnsets(NB), NarrowbandOnsets, Parameters.Stats);
StatsBroadvNarrow = unpaired_ttest(BroadbandOnsets, NarrowbandOnsets, Parameters.Stats);

PairStats.p = nan(3);
PairStats.p(1, 2) = StatsBetavBroad.p;
PairStats.p(1, 3) = StatsBetavNarrow.p;
PairStats.p(2, 3) = StatsBroadvNarrow.p;

DarkColors = Colors * 0.6;
set(gca, 'Units', 'centimeters')
chART.plot.paired_significance_stars(PairStats, 1:3, YLims, DarkColors, PlotProps)
end


function plot_bandwidth_groups(DataBB, DataNB, Colors, PlotProps, Parameters)
% Panel E wrapper: Broad vs Narrow comparison on a single metric.

plot_multiple_distributions({DataBB, DataNB}, {'Broad', 'Narrow'}, Colors, PlotProps, 100, 20)

Stats = unpaired_ttest(DataBB, DataNB, Parameters.Stats);
PairStats.p = nan(2);
PairStats.p(1, 2) = Stats.p;

DarkColors = Colors * 0.6;
set(gca, 'Units', 'centimeters')
chART.plot.paired_significance_stars(PairStats, 1:2, [], DarkColors, PlotProps)
end


function plot_burst_example(Example, BurstDir, BandLabels, BurstColors, YGap, Grid, EEGCorner, Letter, PlotProps)
% Loads the cached bursts for one example recording and plots the EEG
% excerpt with band-colored bursts (spans 2 grid columns), followed by a
% Frequency vs Amplitude scatter (1 column).

load(fullfile(BurstDir, [Example.Filename, '.mat']), 'Bursts', 'EEGSnippet')

%%% restrict bursts and EEG to the requested channels and time window
ChannelIndexes = labels2indexes(Example.Channels, EEGSnippet.chanlocs);
EEGSnippet = pop_select(EEGSnippet, 'channel', ChannelIndexes, 'time', Example.TimeRange);

% only keep bursts in the selected channels; re-map ChannelIndex to the new positions
[KeepBurst, NewChannel] = ismember([Bursts.ChannelIndex], ChannelIndexes);
Bursts = Bursts(KeepBurst);
NewChannel = num2cell(NewChannel(KeepBurst));
[Bursts.ChannelIndex] = NewChannel{:};

% shift burst sample positions to the new time origin
SampleOffset = round(Example.TimeRange(1)*EEGSnippet.srate);
for BurstIdx = 1:numel(Bursts)
    Bursts(BurstIdx).Start = Bursts(BurstIdx).Start - SampleOffset;
    Bursts(BurstIdx).End   = Bursts(BurstIdx).End   - SampleOffset;
end
Bursts([Bursts.Start] < 1 | [Bursts.End] > size(EEGSnippet.data, 2)) = [];

plot_burst_timecourse(EEGSnippet, Bursts, BandLabels, BurstColors, YGap, Grid, EEGCorner, Letter, PlotProps)
plot_burst_frequency_amplitude(Bursts, BandLabels, BurstColors, Grid, EEGCorner, PlotProps)
end


function plot_burst_timecourse(EEGSnippet, Bursts, BandLabels, BurstColors, YGap, Grid, EEGCorner, Letter, PlotProps)
%%% EEG + burst mask
chART.sub_plot([], Grid, EEGCorner, [1 2], true, Letter, PlotProps);
plot_eeg(EEGSnippet.data, EEGSnippet.srate, YGap, PlotProps)
plot_burst_mask(EEGSnippet, Bursts, BandLabels, BurstColors, YGap, PlotProps)
end


function plot_burst_frequency_amplitude(Bursts, BandLabels, BurstColors, Grid, EEGCorner, PlotProps)
%%% Frequency vs Amplitude scatter, one color per band
chART.sub_plot([], Grid, [EEGCorner(1), EEGCorner(2)+2], [1 1], true, '', PlotProps);
hold on
for BandIdx = 1:numel(BandLabels)
    BandBursts = Bursts(strcmp({Bursts.Band}, BandLabels{BandIdx}));
    if isempty(BandBursts); continue; end
    scatter([BandBursts.BurstFrequency], [BandBursts.MeanAmplitude], 15, ...
        BurstColors(BandIdx, :), 'filled', 'MarkerFaceAlpha', .6, 'DisplayName', BandLabels{BandIdx})
end
chART.set_axis_properties(PlotProps)
xlabel('Frequency (Hz)')
ylabel('Amplitude (\muV)')
end
