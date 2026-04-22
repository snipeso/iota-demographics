% Figure 1: examples of iota variability across individuals (clear, weak,
% broadband, absent), shown as spectral hypnograms + two-session spectra.
% Suppl Fig 3-1: examples of non-iota high-frequency peaks (harmonics,
% noise, genuine NREM iota).
% Inputs: Specparam mat files (loaded directly by file path)

% Note: plot_timecourse and plot_spectra_2sessions are defined at the bottom
% of this file. %suggested function: move both to the functions folder.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Channels = Parameters.Channels;
Bands = Parameters.Bands;
PatchColor = Parameters.Colors.IotaPatch;
SpectraYLim = [-.05 1];
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 1

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.yPadding = 5;
PlotProps.Axes.xPadding = 7;
Grid = [4 5];

figure('Units','centimeters','Position',[0 0 28 20])

%%% A-B) clear iota (2 sessions) + spectra overlay
Space = chART.sub_plot([], Grid, [1 1], [1 2], true, 'A', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'EPISL', 'P188_EPISL_Session1.mat');
Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor, 'Session 1');

Space = chART.sub_plot([], Grid, [1 3], [1 2], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'EPISL', 'P188_EPISL_Session2.mat');
[Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor, 'Session 2');

Space = chART.sub_plot([], Grid, [1 5], [], true, '', PlotProps);
plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
legend off

%%% weak iota
Space = chART.sub_plot([], Grid, [2 1], [1 2], true, 'B', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'EPISL', 'P204_EPISL_Session1.mat');
Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor);

Space = chART.sub_plot([], Grid, [2 3], [1 2], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'EPISL', 'P204_EPISL_Session2.mat');
[Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor);

Space = chART.sub_plot([], Grid, [2 5], [], true, '', PlotProps);
plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
legend off

%%% broadband iota
Space = chART.sub_plot([], Grid, [3 1], [1 2], true, 'C', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'ssmd', 'ssmd0122_ssmd_Session1.mat');
Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor);

Space = chART.sub_plot([], Grid, [3 3], [1 2], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'ssmd', 'ssmd0122_ssmd_Session2.mat');
[Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor);

Space = chART.sub_plot([], Grid, [3 5], [], true, '', PlotProps);
plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
legend off

%%% no iota
Space = chART.sub_plot([], Grid, [4 1], [1 2], true, 'D', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'Rebound', 'P242_Rebound_Session1.mat');
Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor);

Space = chART.sub_plot([], Grid, [4 3], [1 2], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'Rebound', 'P242_Rebound_Session3.mat');
[Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor); % note: iota channels only

Space = chART.sub_plot([], Grid, [4 5], [], true, '', PlotProps);
plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)

chART.save_figure('Figure1_TheProblem.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 3-1: NREM iota look-alikes

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [5 3];
YLim = [-.1 1.5];

figure('Units','centimeters','Position',[0 0 20 25])

%%% A) sigma harmonic
Space = chART.sub_plot([], Grid, [1 1], [1 2], true, 'A', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'BMS', 'P049_BMS_Session2.mat');
[Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, 'NREM "iota" as sigma harmonic');

Space = chART.sub_plot([], Grid, [1 3], [], true, '', PlotProps);
plot_spectra_sessions(Spectra1, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)
ylim(YLim)

%%% B) environmental noise
Space = chART.sub_plot([], Grid, [2 1], [1 2], true, 'B', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'BMSAdults', 'P174_BMSAdults_Session2.mat');
[Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, 1:128, Bands.Iota, PatchColor, '"Iota" as environmental noise');

Space = chART.sub_plot([], Grid, [2 3], [], true, '', PlotProps);
plot_spectra_sessions(Spectra1, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)
legend off
ylim(YLim)

%%% C) genuine N2 iota
Space = chART.sub_plot([], Grid, [3 1], [1 2], true, 'C', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'ercp', 'ercp1130_ercp_Session1.mat');
[Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, 1:128, Bands.Iota, PatchColor, 'N2 iota');

Space = chART.sub_plot([], Grid, [3 3], [], true, '', PlotProps);
plot_spectra_sessions(Spectra1, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)
legend off
ylim(YLim)

%%% D) genuine N3 iota
Space = chART.sub_plot([], Grid, [4 1], [1 2], true, 'D', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'wrap', 'wrap0012_wrap_Session1.mat');
[Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, 1:128, Bands.Iota, PatchColor, 'N3 iota');

Space = chART.sub_plot([], Grid, [4 3], [], true, '', PlotProps);
plot_spectra_sessions(Spectra1, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)
legend off
ylim(YLim)

%%% E) poor aperiodic fit artefact
Space = chART.sub_plot([], Grid, [5 1], [1 2], true, 'E', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'SleepLearning', 'P137_SleepLearning_Session2.mat');
[Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, 1:128, Bands.Iota, PatchColor, 'High frequency flare due to poor aperiodic fit');

Space = chART.sub_plot([], Grid, [5 3], [], true, '', PlotProps);
plot_spectra_sessions(Spectra1, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)
legend off
ylim(YLim)

chART.save_figure('SupplFig3-1_NREMiota.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions
% %suggested function: move to functions/plot_spectra_2sessions.m

function plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, IotaRange, PatchColor, YLim)

ColorsREM = chART.color_picker([1, 2], '', 'yellow');
ColorsNREM = chART.color_picker([1, 2], '', 'blue');

hold on
patch([IotaRange(1) IotaRange(2) IotaRange(2) IotaRange(1)], ...
    [YLim(1) YLim(1) YLim(2) YLim(2)], ...
    PatchColor, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off')
plot(Frequencies, squeeze(Spectra1(2, :)), 'LineWidth', 2, 'Color', ColorsNREM(1, :))
plot(Frequencies, squeeze(Spectra2(2, :)), 'LineWidth', 2, 'Color', ColorsNREM(2, :))
plot(Frequencies, squeeze(Spectra1(5, :)), 'LineWidth', 2, 'Color', ColorsREM(1, :))
plot(Frequencies, squeeze(Spectra2(5, :)), 'LineWidth', 2, 'Color', ColorsREM(2, :))

chART.set_axis_properties(PlotProps);
xlabel('Frequency (Hz)')
ylabel('Periodic power (pp)')
legend({'N2 S1', 'N2 S2', 'REM S1', 'REM S2'})
set(legend, 'itemtokensize', [10 10])
ylim(YLim)

end


% %suggested function: move to functions/plot_timecourse.m

function [StagePower, FrequenciesPeriodic] = plot_timecourse(Filepath, Space, PlotProps, Channels, IotaRange, PatchColor, Title)

PlotProps.Axes.yPadding = 5;
load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time')

PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power = squeeze(mean(PeriodicPower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));
Colors = oscip.plot.get_stage_colors(ScoringIndexes);
Grid = [5, 1];

%%% stage color bar
chART.sub_figure(Grid, [1 1], [1, 1], '', PlotProps, Space, false);
StageImage = nan(1, numel(Scoring));
for ScoringIdx = 1:numel(ScoringIndexes)
    StageImage(Scoring(:)' == ScoringIndexes(ScoringIdx)) = ScoringIdx;
end

StageColors = nan([size(StageImage), 3]);
for ScoringIdx = 1:numel(ScoringIndexes)
    isStage = StageImage == ScoringIdx;
    StageColors(:, isStage, :) = repmat(reshape(Colors(ScoringIdx, :), 1, 1, []), 1, nnz(isStage), 1);
end

StagePlot = imagesc(Time(:)', 1, StageColors);
chART.set_axis_properties(PlotProps)
set(StagePlot, 'AlphaData', ~isnan(StageImage))
set(gca, 'YTick', [])
axis off
xlim([Time(1), Time(end)])
if nargin >= 7
    title(Title)
end

%%% spectral hypnogram
chART.sub_figure(Grid, [5 1], [4, 1], '', PlotProps, Space, false)
oscip.plot.spectral_hypnogram(Power, FrequenciesPeriodic, Time, [-.2 1], [])
chART.set_axis_properties(PlotProps)
colormap(flip(PlotProps.Color.Maps.Monochrome))
xlabel('Time (h)')
box off
hold on
XLim = xlim;
patch([XLim(1) XLim(2) XLim(2) XLim(1)], ...
    [IotaRange(1) IotaRange(1) IotaRange(2) IotaRange(2)], ...
    PatchColor, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off')

%%% stage-average spectra (returned for overlay plots)
StagePower = oscip.average.stages(PeriodicPower, Scoring, ScoringIndexes, 10);
StagePower = squeeze(mean(StagePower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));
end
