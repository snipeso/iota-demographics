


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Channels = Parameters.Channels;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


figure('Units','centimeters','Position',[0 0 30 30])

Grid = [4 5];


Space = chART.sub_plot([], Grid, [1 1], [], false, 'A', PlotProps);

Filepath = fullfile(Paths.Processed, "Specparam", 'BMS', 'P066_BMS_Session1.mat');
 SpectraS1 = plot_timecourse(Filepath, Space, PlotProps, Channels);

% Filepath = fullfile(Paths.Processed, "Specparam", 'BMS', 'P066_BMS_Session2.mat');
%  SpectraS2 = plot_timecourse(Filepath);


 function Spectra = plot_timecourse(Filepath, Space, PlotProps, Channels)

load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time')

PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

Power = squeeze(mean(PeriodicPower(labels2indexes(Channels.Iota, Chanlocs)), 1, 'omitnan'));

Colors = oscip.plot.get_stage_colors(ScoringIndexes);

Grid = [4, 1];

%%% plot stages

chART.sub_figure(Grid, [1 1], [1, 1], '', PlotProps, Space, false)
% imagesc of Scoring (array of values from -3 to 1) coding each number with
% a color acording to ScoringIndexes.


% plot periodic power
chART.sub_figure(Grid, [4 1], [3, 1], '', PlotProps, Space, false)
oscip.plot.spectral_hypnogram(Power, FrequenciesPeriodic, Time, [], [min(Frequencies), max(Frequencies)])
xlabel('')

end