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

Filename = {
    {'P188_EPISL_Session1.mat', 'P188_EPISL_Session2.mat'};
    {'P204_EPISL_Session1.mat', 'P204_EPISL_Session2.mat'};
    {'ssmd0122_ssmd_Session1.mat', 'ssmd0122_ssmd_Session2.mat'};
    {'P242_Rebound_Session1.mat', 'P242_Rebound_Session3.mat'};
    };

figure('Units','centimeters','Position',[0 0 28 20])

for FileIdx = 1:numel(Filename)

    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{1}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 2], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor, SessionTitle);

    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{2}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;

    Space = chART.sub_plot([], Grid, [FileIdx 3], [1 2], true, '', PlotProps);
    [Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.Iota, Bands.Iota, PatchColor, SessionTitle);
    Ax = gca;

    Space = chART.sub_plot([], Grid, [FileIdx 5], [], true, '', PlotProps);
    plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
    if FileIdx < numel(Filename)
        legend off
    end
    colormap(Ax, flip(PlotProps.Color.Maps.Monochrome))
end

chART.save_figure('Figure1_TheProblem.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 3-1: NREM iota look-alikes

CacheDir = Paths.Cache;
load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')


PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;

YLim = [-.2 1.2];

Filenames = {
        'P174_BMSAdults_Session2.mat';
            'P137_SleepLearning_Session2.mat';
    'P049_BMS_Session2.mat'; 
    'ercp1130_ercp_Session1.mat';
    'wrap0012_wrap_Session1.mat';
    'P249_SleepLearning_Session1.mat'
    };
Titles = {
        '"Iota" as environmental noise, all channels';
            '"Iota" as environmental noise, few channels';
    'NREM "iota" as sigma harmonic';
    'N2 iota';
    '?';
    '?'
    };
StageIndexes = [2 2 2 2 1 1];

SupplChannels = {1:128; [95   101   100]; Channels.coreEEG;  1:128; 1:128;  [21 25]};
CleanArtefacts = [true, false true, true, true, false];
Grid = [numel(Filenames) 5];
figure('Units','centimeters','Position',[0 0 23 28])

for FileIdx = 1:numel(Filenames)

    Filepath = extract_filepath(Filenames{FileIdx}, Paths);

    % spectrogram
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 3], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    [Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, SupplChannels{FileIdx}, Bands.Iota, [], Titles{FileIdx});
    Ax = gca;

    % channel spectra
    Space = chART.sub_plot([], Grid, [FileIdx 4], [], true, '', PlotProps);
    [Topography, Chanlocs] = plot_all_REM_power(Filepath, Metadata, oscip.plot.get_stage_colors(ScoringIndexes(StageIndexes(FileIdx))), Parameters, PlotProps, StageIndexes(FileIdx), CleanArtefacts(FileIdx));
    ylabel('Periodic power (pp)')
    xlabel('Frequency (Hz)')
    if FileIdx > 1
        legend off
    end
    ylim(YLim)
    title('')

    % topography
    Space = chART.sub_plot([], Grid, [FileIdx 5], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Topography, Chanlocs, [], [], [], 'Linear', PlotProps);
    % colormap(Ax, flip(PlotProps.Color.Maps.Monochrome))
end

chART.save_figure('SupplFig3-1_NREMiota.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions
% %suggested function: move to functions/plot_spectra_2sessions.m

function plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, IotaRange, PatchColor, YLim)

ColorsREM = chART.color_picker([1, 2], '', 'yellow');
ColorsNREM = chART.color_picker([1, 2], '', 'blue');

hold on

if ~isempty(PatchColor)
    patch([IotaRange(1) IotaRange(2) IotaRange(2) IotaRange(1)], ...
        [YLim(1) YLim(1) YLim(2) YLim(2)], ...
        PatchColor, 'FaceAlpha', 0.1, 'EdgeColor', 'none', 'HandleVisibility', 'off')
end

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
xlim([3 45])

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
colormap(gca, flip(PlotProps.Color.Maps.Monochrome))
xlabel('Time (h)')
box off
hold on
XLim = xlim;

if ~isempty(PatchColor)
patch([XLim(1) XLim(2) XLim(2) XLim(1)], ...
    [IotaRange(1) IotaRange(1) IotaRange(2) IotaRange(2)], ...
    PatchColor, 'FaceAlpha', 0.1, 'EdgeColor', 'none', 'HandleVisibility', 'off')
end

%%% stage-average spectra (returned for overlay plots)
StagePower = oscip.average.stages(PeriodicPower, Scoring, ScoringIndexes, 10);
StagePower = squeeze(mean(StagePower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));
end



function [Filepath, SessionTitle] = extract_filepath(Filename, Paths)

FileParts = strsplit(Filename, '_');
Folder = FileParts{2};
Filepath = fullfile(Paths.Processed, "Specparam", Folder, Filename);

Session = extractBefore(FileParts{3}, '.mat');

if strcmp(Session, 'Session1')
    SessionTitle = 'Session 1';
else
    SessionTitle = 'Session 2';
end

end