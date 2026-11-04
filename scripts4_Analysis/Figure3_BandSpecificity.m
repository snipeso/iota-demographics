% Figure 3: iota is stage- and frequency-band-specific. Shows custom band
% detection on an example, band power timecourses, power vs periodic power
% vs peak amplitude across stages, transitions around REM onset/offset, and
% correlations of iota power with REM bout duration.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;
Channels = Parameters.Channels;

AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

NaNThreshold = 0.5;

PrcntREMBins = [0 1, 50 80 90 100];
PrcntREMLabels = {'0%', '<50%', '50-80%', '80-90%', '>90%'};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'Top10ChannelsREMBands')
[Metadata] = adjust_metadata(Metadata);


load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'IntoREMTransitionsByBout', 'IntoREMTransitionMetadata', ...
    'IntoREMStagesByBout', ...
    'TransitionTime', 'MetadataUnique', 'BandLabels', ...
    'NewEpochLength', 'REMQuantiles', 'REMQuantilesMetadata')
TransitionMetadata = MetadataUnique;
TransitionBandLabels = BandLabels;

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')

AllCycleData = adjust_cycle_data(AllCycleData, Metadata);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process transition data (used in panel D and Suppl)

% keep only some bands for transition analysis
KeepBands = ~ismember(TransitionBandLabels, {'Delta', 'Alpha', 'Gamma'});
TransitionBandLabels = TransitionBandLabels(KeepBands);
TransitionsIntoREM = TransitionsIntoREM(:, KeepBands, :);
TransitionsOutofREM = TransitionsOutofREM(:, KeepBands, :);
REMQuantiles = REMQuantiles(:, KeepBands, :);
OutofREMTransitionsByBout = OutofREMTransitionsByBout(:, KeepBands, :);
IntoREMTransitionsByBout  = IntoREMTransitionsByBout(:, KeepBands, :);
nTransitionBands = numel(TransitionBandLabels);

% for panels D & E, only use large amplitude peaks (it still works with
% smaller ones, just the effect is less strong, surprise surprise)
for BandIdx = 1:nTransitionBands
    BandName = TransitionBandLabels{BandIdx};

    TransitionsIntoREM(TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;
    TransitionsOutofREM(TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;

    REMQuantiles(REMQuantilesMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;

    AllCycleData.(['CustomPower_' BandName])(AllCycleData.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold) = nan;
end



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 4

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 35;
Grid = [3 3];

TransitionBandColors = select_band_colors(TransitionBandLabels);

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 24]);

%%% A) example spectra with custom band patches

% ExampleFile = 'P083_BMSSL_Session1.mat';
ExampleFile = 'P226_EPISL_Session2.mat';


Ex = gather_example_data(ExampleFile, Paths, Metadata, Bands, Channels, Top10ChannelsREMBands, BandLabels);
Ex.YLim = [-.07 .83];
ScoringLabels = Ex.ScoringLabels; % kept in scope for panels C and D below

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on
for BandIdx = 1:numel(Ex.CustomBandLabels)
    Range = Ex.CustomBands.(Ex.CustomBandLabels{BandIdx});
    patch([Range(1), Range(2), Range(2), Range(1)], ...
        [Ex.YLim(1), Ex.YLim(1), Ex.YLim(2), Ex.YLim(2)], ...
        Ex.CustomBandColors(BandIdx, :), 'EdgeColor', 'none', 'FaceAlpha', .1, 'HandleVisibility', 'off');
end
plot_spectra_sessions(Ex.StagePower, Ex.FrequenciesPeriodic, Ex.ScoringLabels, Ex.ScoringIndexes, PlotProps)
ylim(Ex.YLim)
xlim(Parameters.FOOOF.FrequencyRange)

ShiftTopRow = .3;
Ax = gca;
Ax.Units = 'centimeters';
Ax.Position(2) = Ax.Position(2)+ShiftTopRow;
Ax.Position(4) = Ax.Position(4)-ShiftTopRow;


%%% B) band power timecourses
chART.sub_plot([], Grid, [1 2], [1 2], true, 'B', PlotProps);
plot_timecourse_example(Ex, PlotProps)

Ax = gca;
Ax.Units = 'centimeters';
Ax.Position(2) = Ax.Position(2)+ShiftTopRow;
Ax.Position(4) = Ax.Position(4)-ShiftTopRow;

%%% C) power vs periodic power vs peak amplitude by stage
SummaryBandLabels = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};
nSummaryBands = numel(SummaryBandLabels);
SummaryColors = flip(select_band_colors(SummaryBandLabels, 4));
SummaryLegend = {'Log power', 'Periodic power', 'Peak amplitude', 'Top 50% R peaks'};
Grid = [3 nSummaryBands];

PlotPropsMini = PlotProps;
PlotPropsMini.Axes.xPadding = 5;

for BandIdx = 1:nSummaryBands
    Band = SummaryBandLabels{BandIdx};

    Power = zscore_nans(Metadata{:, append(ScoringLabels, ['_Power_', Band])});
    PeriodicPower = zscore_nans(Metadata{:, append(ScoringLabels, ['_PeriodicPower_', Band])});
    PeriodicPeak = Metadata{:, append(ScoringLabels, ['_PeakAmplitude_', Band])};

    NoPeak = isnan(PeriodicPeak) & ~isnan(Metadata{:, append(ScoringLabels, ['_Power_', Band])});

    PeriodicPeak(NoPeak) = 0; % make sure to mention in paper

    Median = median(Metadata.(['R_PeakAmplitude_', Band]), 'omitnan');
    TooSmall = PeriodicPeak(:, 5) < Median;
    disp(Median)
    PeriodicPeak = zscore_nans(PeriodicPeak);
    MaxPeriodicPeak = PeriodicPeak;
    MaxPeriodicPeak(TooSmall, :) = nan;

    Letter = ''; if BandIdx == 1; Letter = 'C'; end

    chART.sub_plot([], Grid, [2 BandIdx], [], true, Letter, PlotPropsMini);
    chART.plot.average_rows(cat(3, Power, PeriodicPower, PeriodicPeak, MaxPeriodicPeak), ScoringLabels, SummaryLegend, 'IQ', PlotPropsMini, SummaryColors(:, :, BandIdx));
    
    % change just the top 50% line so its not dominating the image
    Children = get(gca, 'Children');
    LargestPeaks = Children(1);
    LargestPeaks.LineStyle = ':';
    LargestPeaks.Marker = 'o';
    LargestPeaks.LineWidth = 1.5;
    LargestPeaks.MarkerFaceColor = 'none';
    LargestPeaks.MarkerEdgeColor = LargestPeaks.Color;
    if isprop(LargestPeaks, 'Bar')
        LargestPeaks.Bar.LineStyle = 'dotted';
    end
    title(Band);
    ylim([-1.8 3.2])
    if BandIdx == 1
        ylabel('Z-scores');
    end
    if BandIdx ~= 1
        legend off
    else
        set(legend, 'itemtokensize', [15 15], 'location', 'northeast', 'FontSize', PlotPropsMini.Text.LegendSize)
    end
end


%%% D) transitions around REM onset and offset
PlotProps.Axes.yPadding = 2;
Grid = [3 6];
TransitionYLim = [-1.2 .8];

PlotPropsMini = PlotProps;
PlotPropsMini.Axes.xPadding = 1;
PlotPropsMini.Axes.yPadding = 1;

chART.sub_plot([], Grid, [3 1], [1 4], true, 'D', PlotProps); axis off;
SpaceD = chART.sub_plot([], Grid, [3 1], [1 4], false, '', PlotProps);
MiniGrid = [1 3];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotPropsMini, SpaceD, true);
plot_rem_transition(TransitionsIntoREM, TransitionTime, TransitionBandColors, TransitionBandLabels, NaNThreshold, TransitionYLim, PlotProps)
ylabel('Z-scored power');
xlabel('Time (min)');
title('Onset REM');
legend('Location', 'southeast');
set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize);

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotPropsMini, SpaceD, true);
YLimQuantiles = [-.8 .8];
plot_rem_transition(REMQuantiles, linspace(0, 1, size(REMQuantiles, 3)), TransitionBandColors, TransitionBandLabels, NaNThreshold, YLimQuantiles, PlotProps)
plot([1 1], YLimQuantiles, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off');

xlim([-.1  1.1])
title('REM bout');
xlabel('Normalized time');

chART.sub_figure(MiniGrid, [1, 3], [], '', PlotPropsMini, SpaceD, true);
plot_rem_transition(TransitionsOutofREM, TransitionTime, TransitionBandColors, TransitionBandLabels, NaNThreshold, TransitionYLim, PlotProps)
title('Offset REM');
xlabel('Time (min)');


%%% E) band power vs REM bout duration per cycle (one scatter per band)
chART.sub_plot([], Grid, [3 5], [], true, 'E', PlotProps); axis off;

PlotPropsMini.Text.TitleSize = PlotProps.Text.AxisSize;
PlotPropsMini.Text.AxisSize = PlotPropsMini.Text.LegendSize;

SpaceF = chART.sub_plot([], Grid, [3 5], [1 2], false, '', PlotProps);
MiniGrid = [2 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Theta, select_band_colors({'Theta'}), PlotPropsMini)
title('Theta', 'FontSize', PlotProps.Text.AxisSize);

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Sigma,select_band_colors({'Sigma'}), PlotPropsMini)
title('Sigma', 'FontSize', PlotProps.Text.AxisSize);

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Beta, select_band_colors({'Beta'}), PlotPropsMini)
title('Beta', 'FontSize', PlotProps.Text.AxisSize);
xlabel('REM duration (min)');
ylabel('Periodic power (pp)');

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Iota, select_band_colors({'Iota'}), PlotPropsMini)
title('Iota', 'FontSize', PlotProps.Text.AxisSize);
chART.save_figure('Figure3_BandSpecificity.tif', MainResultsFolder, PlotProps)




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions
% %suggested function: move to functions/plot_scatter.m

function Ex = gather_example_data(ExampleFile, Paths, Metadata, Bands, Channels, Top10ChannelsREMBands, BandLabels)
% Load and prepare the single-recording example used in panels A and B:
% stage-averaged periodic spectra, custom band ranges/colors, and the
% per-band power timecourse. Everything is bundled into the struct Ex.

ExampleParts = split(extractBefore(ExampleFile, '.mat'), '_');
ExampleFilepath = fullfile(Paths.Processed, "Specparam", ExampleParts{2}, ExampleFile);

load(ExampleFilepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', ...
    'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time', 'ScoringLabels')
ExamplePeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

RowIdx = strcmp(Metadata.Participant, ExampleParts{1}) & ...
    Metadata.Session == str2double(extractAfter(ExampleParts{3}, 'Session'));

CustomBands_AllStages = oscip.utils.bandtable2struct(Metadata(RowIdx, :), Bands, ScoringLabels, []);
CustomBands = struct();
CustomBands.Theta = CustomBands_AllStages(5).Theta;
CustomBands.Sigma = CustomBands_AllStages(2).Sigma;
CustomBands.Beta  = CustomBands_AllStages(5).Beta;
CustomBands.Iota  = CustomBands_AllStages(5).Iota;
CustomBandLabels = fieldnames(CustomBands);

StagePower = oscip.average.stages(ExamplePeriodicPower, Scoring, ScoringIndexes, 10);
StagePower = squeeze(mean( ...
    StagePower(labels2indexes(Channels.coreEEG, Chanlocs), :, :), 1, 'omitnan'));

Top10Example = squeeze(Top10ChannelsREMBands(RowIdx, :, :));
ExampleChannels = struct();
for BandIdx = 1:numel(CustomBandLabels)
    BandRow = find(strcmp(BandLabels, CustomBandLabels{BandIdx}));
    Labels = Top10Example(BandRow, :);
    Labels(isnan(Labels)) = [];
    ExampleChannels.(CustomBandLabels{BandIdx}) = Labels;
end

Ex.CustomBands         = CustomBands;
Ex.CustomBandLabels    = CustomBandLabels;
Ex.CustomBandColors    = select_band_colors(CustomBandLabels);
Ex.StagePower          = StagePower;
Ex.FrequenciesPeriodic = FrequenciesPeriodic;
Ex.ScoringLabels       = ScoringLabels;
Ex.ScoringIndexes      = ScoringIndexes;
Ex.BandPower           = band_timecourses(ExamplePeriodicPower, FrequenciesPeriodic, Chanlocs, CustomBands, ExampleChannels);
Ex.Scoring             = Scoring;
Ex.Time                = Time;

end


function plot_timecourse_example(Ex, PlotProps)
% Panel B: per-band periodic power timecourse (left axis) across the night,
% with the hypnogram on the right axis. Ex is the struct from
% gather_example_data.

yyaxis right
hold on
ScoringColor = [.7 .7 .7 .3];
plot(Ex.Time, Ex.Scoring, 'Color', ScoringColor);
chART.set_axis_properties(PlotProps)
yticks(Ex.ScoringIndexes)
yticklabels(Ex.ScoringLabels)
set(gca, 'ycolor', ScoringColor(1:3))
ylim([-3.1 1.2])

yyaxis left
hold on
set(gca, 'YColor', 'k')
for BandIdx = 1:numel(Ex.CustomBandLabels)
    Band = Ex.BandPower(BandIdx, :);
    Band = smoothdata(Band, 'loess', 50, 'omitnan');
    if BandIdx == numel(Ex.CustomBandLabels)
        Width = PlotProps.Line.Width*1.7;
        Transparancy = 1;
    else
        Width = PlotProps.Line.Width*.75;
        Transparancy = 0.55;
    end
    plot(Ex.Time, Band, '-', 'LineWidth', Width, 'Color', [Ex.CustomBandColors(BandIdx, :), Transparancy]);
end
legend(Ex.CustomBandLabels);
set(legend, 'itemtokensize', [10 10], 'location', 'northwest', 'FontSize', PlotProps.Text.LegendSize)
axis tight
ylim(Ex.YLim)
xlabel('Time (h)');
ylabel('Periodic power (pp)');
end


function plot_rem_transition(TransitionData, TransitionTime, BandColors, BandLabels, NaNThreshold, YLim, PlotProps)
hold on
for BandIdx = 1:numel(BandLabels)
    Data = squeeze(TransitionData(:, BandIdx, :));

    if strcmp(BandLabels{BandIdx}, 'Iota') % exception for iota, so more visibile
        Width = PlotProps.Line.Width*1.7;
        Transparancy = 1;
    else
        Width = PlotProps.Line.Width*.75;
        Transparancy = 0.75;
    end

        plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), ...
            'Color', [BandColors(BandIdx, :), Transparancy], 'LineWidth', Width, 'DisplayName', BandLabels{BandIdx});
    
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off');
end



function plot_scatter(X, Y, C, PlotProps)
scatter(X, Y, 10, C, 'filled', 'MarkerFaceAlpha', .3);
colormap(PlotProps.Color.Maps.Rainbow)
chART.set_axis_properties(PlotProps)
clim([3 70])
[R, p] = corr(X, Y, 'rows', 'complete');
Lines = lsline;
set(Lines, 'Color', 'k')
axis tight
XLim = xlim;
YLim = [0 1.4];
ylim(YLim)
RText = regexprep(sprintf('%.2f', R), '^(-?)0\.', '$1.');
if p < .001
    PText = 'p < .001';
else
    PText = ['p = ', regexprep(sprintf('%.3f', p), '^0\.', '.')];
end
text(XLim(1) + .05*range(XLim), YLim(2) - .05*range(YLim), ['R = ', RText, '; ', PText], ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'FontSize', PlotProps.Text.LegendSize, 'FontName', PlotProps.Text.FontName);
set(gca, 'FontSize', PlotProps.Text.LegendSize)
end



function zData = zscore_nans(Data)
% NOTE THIS zscores across all peak values of all participants within a
% band

Mean = mean(Data(:), 'omitnan');
STD = std(Data(:), 0, 'omitnan');
zData = (Data - Mean)./STD;

end

function MeanData = nan_masked_mean(Data, Threshold)
% Smooths and averages across rows, then masks timepoints where > Threshold
% fraction of rows are NaN. Actually not used in practice because I
% interpolate missing timepoints now
arguments
Data 
Threshold = 0.5
end

Data(all(isnan(Data), 2), :) = [];
MeanData = mean(Data, 1, 'omitnan');
MeanData(mean(isnan(Data), 1) > Threshold) = NaN;
end


function plot_spectra_sessions(Spectra, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)

Colors = oscip.plot.get_stage_colors(ScoringIndexes);

hold on
for StageIdx = 1:numel(ScoringLabels)
    if StageIdx < numel(ScoringLabels)
        Scale = .75;
    else
        Scale = 1.7;
    end
plot(Frequencies, squeeze(Spectra(StageIdx, :)), 'LineWidth', PlotProps.Line.Width*Scale, 'Color',Colors(StageIdx, :));
end

chART.set_axis_properties(PlotProps);
xlabel('Frequency (Hz)');
ylabel('Periodic power (pp)');
legend(ScoringLabels);
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
ylim([-.1 1.5])
end
