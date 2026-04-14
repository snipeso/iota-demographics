%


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

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')
Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};

MetadataUnique = unique_metadata(Metadata, 'Participant');
MetadataUnique.R_PeakAmplitude_Iota(isnan( MetadataUnique.R_PeakAmplitude_Iota)) = 0;
MetadataUnique(MetadataUnique.R_PeakFrequency_Iota < 26, :) = []; % just quality check, dont use in final figure
% MetadataUnique.IotaClass = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, Parameters.IotaThresholds));
MetadataUnique.Size = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, [-inf Parameters.AmplitudeThreshold inf]));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

%% Figure 5

PlotProps = Parameters.PlotProps.Manuscript;

Grid = [3 3];

figure('Units', 'centimeters', 'Position', [0 0 24 20])


%%% A) Correlations with age
Beta = chART.utils.dull_colors(chART.color_picker(1, '', 'yellow'), 1.5);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.5);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);

ColorCategory = 'Lab';
ColorCategory = 'Size';
Colors = select_band_colors({'Iota'}, [1 4]);
Colors = [Colors(4, :); select_band_colors({'Iota'})];

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
plot_scatterplot_band(MetadataUnique, MetadataUnique.R_PeakFrequency_Iota, PlotProps)

title('Frequency')
ylabel('Frequency (Hz)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 2], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, MetadataUnique.R_PeakAmplitude_Iota, PlotProps)

title('Amplitude')
legend off
ylabel('Periodic power (pp)')
xlabel('Age (y)')


chART.sub_plot([], Grid, [1 3], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota, PlotProps)

title('Bandwidth')
legend off
ylabel('Frequency (Hz)')
xlabel('Age (y)')
colormap(Colormap)

function plot_scatterplot_band(Metadata, Y, PlotProps)
scatter(Metadata.Age, Y, mat2gray(Metadata.R_PeakAmplitude_Iota, [1 40]), ...
    Metadata.R_PeakFrequency_Iota, 'filled', 'MarkerFaceAlpha',.6)
chART.set_axis_properties(PlotProps)
axis tight
xlim([3 70])
clim([25 40])
end

%%
Grid = [3 2];

%%% B) Topographies
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, 'B', PlotProps);


%%% C) example spectra

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
Space = chART.sub_plot([], Grid, [3 2], [2 1], true, 'C', PlotProps);

MiniGrid = [2 2];

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ADHD', 'P003_ADHD_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)
ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrow band', .45, .5, PlotProps)

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ercp', 'ercp1062_ercp_Session1.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps)
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
chART.plot.vertical_text('Broad band', .45, .5, PlotProps)

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'EPISL', 'P188_EPISL_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'Rebound', 'P236_Rebound_Session2.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps)
xlabel('Frequency (Hz)')

function plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)

YLim = [-.1 1.2];

REMIdx = 5;

Parts = split(Filepath, '\'); % this is going to break with different OS
File = Parts{end};
Dataset = Parts{end-1};
PartsFilename = split(File, '_');
Participant = PartsFilename{1};
Session = str2double(extractBetween(PartsFilename{3}, 'Session', '.'));

RowIdx = strcmp(Metadata.Dataset, Dataset) & strcmp(Metadata.Participant, Participant) & Session==Metadata.Session;
Channel = Metadata.R_PeakChannel_Iota(RowIdx, :);
Peak = Metadata.R_PeakFrequency_Iota(RowIdx, :);
Amp = Metadata.R_PeakAmplitude_Iota(RowIdx, :);


load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts', 'Frequencies')

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
EpochPowerCore = EpochPower(KeepChannels, :, :);

[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
    EpochPowerCore, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
hold on
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, REMIdx, :)), 'Color',[.7 .7 .7 .2])
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth',3)
plot([Peak Peak], [YLim(1), Amp], 'Color','k')

chART.set_axis_properties(PlotProps)
xticks([10 20 30 40])
box off
ylim(YLim)
axis on

title([num2str(round(Metadata.Age(RowIdx))), ' y.o.'])
end