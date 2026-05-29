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
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 1

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.yPadding = 5;
PlotProps.Axes.xPadding = 7;
Grid = [4 5];
SpectraYLim = [-.05 .75];
PatchColor = select_band_colors({'Iota'});

Channels.coreEEG = [123 27 36 104 70 83];

Filename = {
    {'P083_BMSSL_Session1.mat', 'P083_BMSSL_Session2.mat'};
    {'P204_EPISL_Session1.mat', 'P204_EPISL_Session2.mat'};
    {'ssmd0122_ssmd_Session1.mat', 'ssmd0122_ssmd_Session2.mat'};
    {'P242_Rebound_Session1.mat', 'P242_Rebound_Session3.mat'};
    };

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 20])

for FileIdx = 1:numel(Filename)

    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{1}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 2], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);
    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{2}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;

    Space = chART.sub_plot([], Grid, [FileIdx 3], [1 2], true, '', PlotProps);
    [Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);

    Space = chART.sub_plot([], Grid, [FileIdx 5], [], true, '', PlotProps);
    plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
    if FileIdx < numel(Filename)
        legend off
    end
end

chART.save_figure('Figure2_TheProblem.tif', MainResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 3-1: NREM iota look-alikes

CacheDir = Paths.Cache;
load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'AllPeriodicSpectra', 'FrequenciesPeriodic', 'Chanlocs')

Metadata = adjust_metadata(Metadata);
ChanlocsCore = Chanlocs; % coreEEG chanlocs from cache; don't let the loop overwrite this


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
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 28])

StageLabelsLocal = {'N3', 'N2', 'N1', 'W', 'R'};

for FileIdx = 1:numel(Filenames)

    Filepath = extract_filepath(Filenames{FileIdx}, Paths);
    Color = oscip.plot.get_stage_colors(ScoringIndexes(StageIndexes(FileIdx)));

    % spectrogram (needs per-epoch data — loaded from file)
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 3], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    [Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, SupplChannels{FileIdx}, Bands.Iota, [], Titles{FileIdx}, YLim);
    Ax = gca;

    % channel spectra
    Space = chART.sub_plot([], Grid, [FileIdx 4], [], true, '', PlotProps);
    Parts = strsplit(Filenames{FileIdx}, '_');
    RecIdx = Metadata.RecordingIndex(strcmp(Metadata.Dataset, Parts{2}) & strcmp(Metadata.Participant, Parts{1}) & Metadata.Session==str2double(extractBetween(Parts{3}, 'Session', '.')));
    if CleanArtefacts(FileIdx)
        [Topography, ChanlcsFig] = plot_all_REM_power(squeeze(AllPeriodicSpectra(RecIdx,:,:,:)), FrequenciesPeriodic, ChanlocsCore, Metadata(RecIdx,:), Color, Parameters, PlotProps, StageIndexes(FileIdx));
    else
        [PSP, FP, CL] = load_periodic_spectra_uncleaned(Filepath, Parameters);
        MetaRow = Metadata(RecIdx, :);
        MetaRow.([StageLabelsLocal{StageIndexes(FileIdx)}, '_PeakChannel_Iota']) = nan; % channel index invalid for all-channel uncleaned data
        [Topography, ChanlcsFig] = plot_all_REM_power(PSP, FP, CL, MetaRow, Color, Parameters, PlotProps, StageIndexes(FileIdx));
    end
    ylabel('Periodic power (pp)')
    xlabel('Frequency (Hz)')
    if FileIdx > 1
        legend off
    end
    ylim(YLim)
    title('')

    % topography
    Space = chART.sub_plot([], Grid, [FileIdx 5], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Topography, ChanlcsFig, [], [], [], 'Linear', PlotProps);
end

chART.save_figure('SupplFig1-1_NREMiota.tif', SupplResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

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
legend({'N2 Night1', 'N2 Night2', 'R Night1', 'R Night2'})
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
ylim(YLim)
xlim([3 45])

end

function [StagePower, FrequenciesPeriodic] = plot_timecourse(Filepath, Space, PlotProps, Channels, IotaRange, PatchColor, Title, CLim)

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
chART.sub_figure(Grid, [5 1], [4, 1], '', PlotProps, Space, false);
oscip.plot.spectral_hypnogram(Power, FrequenciesPeriodic, Time, CLim, [])
chART.set_axis_properties(PlotProps)
colormap(flip(PlotProps.Color.Maps.Monochrome))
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



function [PeriodicStagePower, FrequenciesPeriodic, Chanlocs] = load_periodic_spectra_uncleaned(Filepath, Parameters)
% Loads a specparam file and computes periodic stage power without artefact
% removal or channel restriction, for cases where the raw all-channel signal
% is intentionally needed (e.g. showing noise patterns across all channels).
load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Frequencies')
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power( ...
    EpochPower, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
end


function [Filepath, SessionTitle] = extract_filepath(Filename, Paths)

FileParts = strsplit(Filename, '_');
Folder = FileParts{2};
Filepath = fullfile(Paths.Processed, "Specparam", Folder, Filename);

Session = extractBefore(FileParts{3}, '.mat');

if strcmp(Session, 'Session1')
    SessionTitle = 'Night 1';
else
    SessionTitle = 'Night 2';
end

end