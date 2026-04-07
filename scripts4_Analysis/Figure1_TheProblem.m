


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Channels = Parameters.Channels;
PlotProps = Parameters.PlotProps.Manuscript;
Bands = Parameters.Bands;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


figure('Units','centimeters','Position',[0 0 30 30])

Grid = [4 5];


Space = chART.sub_plot([], Grid, [1 1], [1 2], true, 'A', PlotProps);

Filepath = fullfile(Paths.Processed, "Specparam", 'BMS', 'P066_BMS_Session1.mat');

Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels,  'Session 1');

 Space = chART.sub_plot([], Grid, [1 3], [1 2], true, 'B', PlotProps);
 title('Session 2')
Filepath = fullfile(Paths.Processed, "Specparam", 'BMS', 'P066_BMS_Session2.mat');
 [Spectra2, Frequencies] = plot_timecourse(Filepath,  Space, PlotProps, Channels,  'Session 2');

  Space = chART.sub_plot([], Grid, [1 5], [], true, 'C', PlotProps);
 plot_spectra(Spectra1, Spectra2, Frequencies, PlotProps)


  function plot_spectra(Spectra1, Spectra2, Frequencies, PlotProps)

ColorsREM = chART.color_picker([1, 2], '', 'yellow');
ColorsNREM = chART.color_picker([1, 2], '', 'blue');

  hold on
  plot(Frequencies, squeeze(Spectra1(5, :)), 'LineWidth', 2, 'Color',ColorsREM(1, :))
    plot(Frequencies, squeeze(Spectra2(5, :)), 'LineWidth', 2, 'Color',ColorsREM(2, :))

      plot(Frequencies, squeeze(Spectra1(2, :)), 'LineWidth', 2, 'Color',ColorsNREM(1, :))
    plot(Frequencies, squeeze(Spectra2(2, :)), 'LineWidth', 2, 'Color',ColorsNREM(2, :))
chART.set_axis_properties(PlotProps)

  end



  function [StagePower, FrequenciesPeriodic] = plot_timecourse(Filepath, Space, PlotProps, Channels, Title)

load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time')

PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

Power = squeeze(mean(PeriodicPower(labels2indexes(Channels.Iota, Chanlocs), :, :), 1, 'omitnan'));

Colors = oscip.plot.get_stage_colors(ScoringIndexes);

Grid = [4, 1];

%%% plot stages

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
if exist('Title', 'var')
    title(Title)
end


% plot periodic power
chART.sub_figure(Grid, [4 1], [3, 1], '', PlotProps, Space, false)
oscip.plot.spectral_hypnogram(Power, FrequenciesPeriodic, Time, [], [])
xlabel('')
chART.set_axis_properties(PlotProps)
colormap(PlotProps.Color.Maps.Linear)
xlabel('Time (h)')


% save spectra 
StagePower = oscip.average.stages(PeriodicPower, Scoring, ScoringIndexes,  10);
StagePower = squeeze(mean(StagePower(labels2indexes(Channels.Iota, Chanlocs), :, :), 1, 'omitnan'));
end
