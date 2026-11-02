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
ScoringIndexes = Parameters.Labels.ScoringIndexes;
CacheDir = Paths.Cache;
IotaThresholds =  [-inf .3 inf ];
IotaBinLabels ={ '< 0.3 pp', '> 0.3 pp'};
BandRange = 1.5; % Hz: |f1 - f2| <= BandRange counts as the "same peak"
% across sessions. Used by both Fig 3F (figure_consistency_data)
% and the 3.1 stats block (bootstrap_within_diff).
nIotaBins = numel(IotaThresholds) - 1;
PatchColor = select_band_colors({'Iota'});


MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'AllPeriodicSpectra', 'AllPeriodicPeaks', 'FrequenciesPeriodic', 'ScoringLabels')

[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, false, 'Sessions');


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%%
%%% claudetodo: move this somewhere more fitting
clc
disp(['W alpha: ', mean_sd_string(mean(Metadata.W_PeakAmplitude_Alpha, 'omitnan'), std(Metadata.W_PeakAmplitude_Alpha, 'omitnan')), ' pp'])
disp(['N2 sigma: ', mean_sd_string(mean(Metadata.N2_PeakAmplitude_Sigma, 'omitnan'), std(Metadata.N2_PeakAmplitude_Sigma, 'omitnan')), ' pp'])
disp(['R iota: ', mean_sd_string(mean(Metadata.R_PeakAmplitude_Iota, 'omitnan'), std(Metadata.R_PeakAmplitude_Iota, 'omitnan')), ' pp'])


%% Figure 2

PlotProps = Parameters.PlotProps.Manuscript;
YLims = [0 1.5];

SpectraYLim = [-.05 .75];

Grid = [2, 4];

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 14])

%%% A
Filenames = {'P083_BMSSL_Session1.mat', 'P083_BMSSL_Session2.mat'};

[Filepath, SessionTitle] = extract_filepath(Filenames{1}, Paths);
Space = chART.sub_plot([], Grid, [1 1], [1 2], true, 'A', PlotProps);
Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);
[Filepath, SessionTitle] = extract_filepath(Filenames{2}, Paths);

Shift = .3;
set(gca, 'Units', 'centimeters')
Pos = get(gca, 'Position');
Pos(1) = Pos(1) + Pos(3);
Pos(2) = Pos(2) + 1.1;

StageColors = oscip.plot.get_stage_colors(ScoringIndexes);
for StageIdx = 1:numel(ScoringIndexes)
    Idx = numel(ScoringIndexes)- StageIdx + 1;
annotation('textbox', 'Units', 'centimeters', 'Position', Pos, 'String', ScoringLabels{Idx},'EdgeColor', 'none', 'Color', StageColors(Idx, :), 'FontName',PlotProps.Text.FontName, 'FontSize',PlotProps.Text.LegendSize);
Pos = [ Pos(1), Pos(2)-Shift, Pos([3, 4])];
end

Space = chART.sub_plot([], Grid, [1 3], [1 2], true, '', PlotProps);
[Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);


%%% B) peak property illustration on an example spectrum
RecIdx = strcmp(Metadata.Dataset, 'BMSSL') & strcmp(Metadata.Participant, 'P083') & Metadata.Session==1;

[PeriodicStagePower, FrequenciesPeriodic, IotaPeak] = gather_panel_a_data(RecIdx, AllPeriodicSpectra, AllPeriodicPeaks, FrequenciesPeriodic, Metadata, Parameters);

chART.sub_plot([], Grid, [2, 1], [], true, 'B', PlotProps);
plot_example_spectrum(PeriodicStagePower, FrequenciesPeriodic, IotaPeak, Parameters, PlotProps);
ylim(YLims)


%%% C-E) night-to-night consistency: frequency, amplitude, bandwidth (cols 1-3 of row 2)
StageName= 'R';
BandName = 'Iota';
[Frequencies1, Frequencies2, Amplitudes, InRange, OutofRange] = frequency_consistency_data( ...
    MetadataNight1, MetadataNight2, StageName, BandName, BandRange, IotaThresholds);

NightMeasures = {'PeakFrequency', 'PeakAmplitude', 'PeakBandwidth'};
NightXLabels = {'Night 1 frequency (Hz)', 'Night 1 amplitude (pp)', 'Night 1 bandwidth (Hz)'};
NightYLabels = {'Night 2 frequency (Hz)', 'Night 2 amplitude (pp)', 'Night 2 bandwidth (Hz)'};

% per-participant mean iota amplitude across nights drives the split shading
MeanIotaAmp = mean([MetadataNight1.([StageName, '_PeakAmplitude_', BandName]), ...
    MetadataNight2.([StageName, '_PeakAmplitude_', BandName])], 2, 'omitnan');

AmpColors = cat(3, flip(chART.color_picker([1, nIotaBins], '', 'pink')), ...
    flip(chART.color_picker([1, nIotaBins], '', 'olive')), ...
    flip(chART.color_picker([1, nIotaBins], '', 'orange')));

Letters = PlotProps.Indexes.Letters(2+[1:3]);
for MeasureIdx = 1:numel(NightMeasures)
    Letter = Letters{MeasureIdx};
    chART.sub_plot([], Grid, [2, MeasureIdx+1], [], true, Letter, PlotProps);
    Col = [StageName, '_', NightMeasures{MeasureIdx}, '_', BandName];
    X = MetadataNight1.(Col);
    Y = MetadataNight2.(Col);
    plot_night_consistency(X, Y, MeanIotaAmp, IotaThresholds, AmpColors(:, :, MeasureIdx), IotaBinLabels, ...
        NightXLabels{MeasureIdx}, NightYLabels{MeasureIdx}, PlotProps, [])
    if MeasureIdx == 2
        ylim(YLims)
    end
    legend
    set(legend, 'ItemTokenSize', [10 10], 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize)
end



chART.save_figure('Figure2_NightConsistency.tif', MainResultsFolder, PlotProps)





%% Suppl Figure 2-1

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.yPadding = 5;
% PlotProps.Axes.xPadding = 7;
PlotProps.Figure.Padding = 10;
SpectraYLim = [-.05 .75];

Channels.coreEEG = [123 27 36 104 70 83];

Filename = {
    % {'P204_EPISL_Session1.mat', 'P204_EPISL_Session2.mat'};
      {'P273_Synhom_Session1.mat', 'P273_Synhom_Session2.mat'};
    {'ssmd0122_ssmd_Session1.mat', 'ssmd0122_ssmd_Session2.mat'};
    { 'vici0001_vici_Session1.mat', 'vici0001_vici_Session2.mat'};
    {'P240_Rebound_Session1.mat', 'P240_Rebound_Session2.mat'};
    };

Grid = [size(Filename, 1)+1, 5];
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 26])

for FileIdx = 1:numel(Filename)

    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{1}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 2], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    Spectra1 = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);
    [Filepath, SessionTitle] = extract_filepath(Filename{FileIdx}{2}, Paths);   if FileIdx ~= 1; SessionTitle = '';end;

    Space = chART.sub_plot([], Grid, [FileIdx 3], [1 2], true, '', PlotProps);
    [Spectra2, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, Channels.coreEEG, Bands.Iota, PatchColor, SessionTitle, SpectraYLim);

    Space = chART.sub_plot([], Grid, [FileIdx 5], [], true, '', PlotProps);
    plot_spectra_2sessions(Spectra1, Spectra2, Frequencies, PlotProps, Bands.Iota, PatchColor, SpectraYLim)
            set(legend, 'fontsize', PlotProps.Text.LegendSize-1, 'ItemTokenSize', [5 5])

    if FileIdx > 1
        legend off
    end
end

Grid = [size(Filename, 1)+1, 4];
PlotProps.Axes.yPadding = 20;



%%% B) peak amplitude histogram
PlotBands = {'W_PeakAmplitude_Alpha', 'N2_PeakAmplitude_Sigma', 'R_PeakAmplitude_Iota'};
Legend = {'W alpha', 'N2 sigma', 'R iota'};
Colors = select_band_colors(extractAfter(PlotBands, '_PeakAmplitude_'));

chART.sub_plot([], Grid, [size(Filename, 1)+1, 1], [], true, PlotProps.Indexes.Letters(FileIdx+1), PlotProps);
hold on
for BandIdx = 1:numel(PlotBands)
    histogram(MetadataUnique.(PlotBands{BandIdx}), -.1:.1:2.2, 'FaceColor', Colors(BandIdx, :), 'EdgeColor', 'none')
end
chART.set_axis_properties(PlotProps)
xlabel('Peak amplitude (pp)')
ylabel('# participants')
legend(Legend, 'Location', 'northeast')
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)


%%% C) ICC by amplitude: sigma and iota
chART.sub_plot([], Grid, [size(Filename, 1)+1, 2], [], true, PlotProps.Indexes.Letters(FileIdx+2), PlotProps);
PlotProps.Scatter.Size = 3;
PlotProps.Line.Width = 1;
hold on
plot([.3 .3], [.45 1], ':', 'Color', [.5 .5 .5], 'LineWidth', 0.5, 'HandleVisibility', 'off')
plot_icc_by_amplitude(MetadataNight1, MetadataNight2, 'Sigma', 'N2', select_band_colors({'Sigma'}), PlotProps, 0:0.1:1)
plot_icc_by_amplitude(MetadataNight1, MetadataNight2, 'Iota', 'R', select_band_colors({'Iota'}), PlotProps, 0:0.1:1)
ylim([.6 1])
xticks(0:.2:1.4)
xlim([0 1.4])
legend({'N2 sigma', 'R iota'}, 'Location', 'southeast')
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

%%% F) count of participants with matching vs non-matching peaks per bin (col 4 of row 2)
chART.sub_plot([], Grid, [size(Filename, 1)+1, 3], [], true, PlotProps.Indexes.Letters(FileIdx+3), PlotProps);
plot_peakfrequency_match_counts(InRange, OutofRange, Frequencies1, Frequencies2, IotaBinLabels, PlotProps);

% Counts and amplitude of peaks detected in only one night now live in
% Stats2_Minor.m (inter-session reliability section).
AmplitudeColors = [[.8 .8 .8]; AmpColors(:, :, 1)];
%%% G) pie chart of participants by amplitude category (col 5 of row 2)
MetadataUnique = MetadataUnique;
SizeLabels = [{'No peak'}, IotaBinLabels];
SizeIndex = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
Size = repmat(SizeLabels(1), size(SizeIndex));
for BinIdx = 1:nIotaBins
    Size(SizeIndex == BinIdx) = SizeLabels(BinIdx + 1);
end
MetadataUnique.Size = categorical(Size, SizeLabels);

chART.sub_plot([], Grid, [size(Filename, 1)+1, 4], [], true,  PlotProps.Indexes.Letters(FileIdx+4), PlotProps); axis off
chART.sub_plot([], Grid, [size(Filename, 1)+1, 4], [], false, '', PlotProps);
plot_category_pie(MetadataUnique.Size, SizeLabels, AmplitudeColors, PlotProps)
axis tight

chART.save_figure('SupplFigure2-1.tif', SupplResultsFolder, PlotProps)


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
    'Likely muscle or ocular artefact'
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

chART.save_figure('SupplFig2-2_NREMiota.tif', SupplResultsFolder, PlotProps)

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
Pos = get(gca, 'Position');
chART.sub_figure(Grid, [1 1], [1, 1], '', PlotProps, Space, false);
PosO = get(gca, 'Position');
set(gca, "Position", [Pos(1), PosO(2), Pos(3), PosO(4)])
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
PosO = get(gca, 'Position');
set(gca, "Position", [Pos(1), PosO(2), Pos(3), PosO(4)])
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
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, ...
    Parameters.FOOOF.MeanSmoothSpan, ...
    struct('peak_width_limits', Parameters.FOOOF.peak_width_limits));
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



function [PeriodicStagePower, FrequenciesPeriodic, IotaPeak] = gather_panel_a_data(RecIdx, AllPeriodicSpectra, AllPeriodicPeaks, FrequenciesPeriodic, Metadata, Parameters)
% Extracts pre-computed periodic spectra and peak info for the panel A example (P040 BMS Session1).

BandLabels = fieldnames(Parameters.Bands);

PrettyBump = .05; % cosmetic upward shift so the example doesn't sit on zero
PeriodicStagePower = squeeze(AllPeriodicSpectra(RecIdx, :, :, :)) + PrettyBump;

IotaBandIdx = find(strcmp(BandLabels, 'Iota'));
IotaPeak = squeeze(AllPeriodicPeaks(RecIdx, 5, IotaBandIdx, :)); % stage 5 = REM
IotaPeak(2) = IotaPeak(2) + PrettyBump;
end


function [Frequencies1, Frequencies2, Amplitudes, InRange, OutofRange] = frequency_consistency_data( ...
    Metadata1, Metadata2, StageName, BandName, BandRange, IotaThresholds)
% Extracts session-pair frequencies, mean amplitudes, and per-bin match counts.

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);
Amplitudes   = mean([Metadata1.([StageName, '_PeakAmplitude_', BandName]), ...
    Metadata2.([StageName, '_PeakAmplitude_', BandName])], 2, 'omitnan');
isMatch = abs(Frequencies2 - Frequencies1) <= BandRange;
valid   = isfinite(Frequencies1) & isfinite(Frequencies2);

nIotaBins  = numel(IotaThresholds) - 1;
InRange    = nan(nIotaBins, 1);
OutofRange = nan(nIotaBins, 1);
for BinIdx = 1:nIotaBins
    Subset = Amplitudes >= IotaThresholds(BinIdx) & Amplitudes < IotaThresholds(BinIdx+1);
    InRange(BinIdx)    = nnz(Subset & valid & isMatch);
    OutofRange(BinIdx) = nnz(Subset & valid & ~isMatch);
end
end


function plot_peakfrequency_match_counts(InRange, OutofRange, Frequencies1, Frequencies2, IotaBinLabels, PlotProps)
% Stacked bars of same-peak vs different-peak counts per amplitude bin,
% with a no-peak bar at position 0 and percent labels inside each bar.

hold on
chART.plot.stacked_bars([InRange, OutofRange], 1:numel(InRange), [], {'Same peak', 'Different peak'}, PlotProps, chART.color_picker([1 2], '', 'pink'));
ylabel('# participants')
set(gca, 'XTickLabelRotation', 30)

BothNan   = isnan(Frequencies1) & isnan(Frequencies2);
OneNan    = xor(isnan(Frequencies2), isnan(Frequencies1));
BothNanTot = nnz(BothNan);
OneNanTot  = nnz(OneNan);
Bars = chART.plot.stacked_bars([BothNanTot, OneNanTot], 0, [], {}, PlotProps, chART.color_picker([1 2], '', 'gray'));
Bars(1).HandleVisibility = 'off';
Bars(2).HandleVisibility = 'off';
xlim([-0.75 numel(IotaBinLabels)+.75])
xticks(0:numel(IotaBinLabels))
xticklabels([, 'No peak', IotaBinLabels])

Total          = InRange + OutofRange;
PercentInRange = 100 * InRange ./ Total;
NanTotal       = BothNanTot + OneNanTot;
PercentBothNan = 100 * BothNanTot / NanTotal;
TextX       = [0, 1:numel(InRange)];
TextPercent = [PercentBothNan; PercentInRange];
TextTotal   = [NanTotal; Total];

for BinIdx = 1:numel(TextX)
    if TextTotal(BinIdx) == 0; continue; end
    text(TextX(BinIdx), 6, [num2str(round(TextPercent(BinIdx))), '%'], ...
        'Color', 'w', 'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.LegendSize, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle')
end
end


function plot_night_consistency(X, Y, Amplitudes, AmplitudeThresholds, BinColors, BinLabels, XLabel, YLabel, PlotProps, SamePeakRange)
% Scatter of night 1 vs night 2 values for a single peak metric, colored by
% per-participant mean iota amplitude bin. Adds identity line and a
% corner-correlation annotation (computed across all valid points).
% SamePeakRange (optional): when non-empty, adds two dotted lines at
% y = x +/- SamePeakRange marking the "same peak" tolerance band.

Valid = ~isnan(X) & ~isnan(Y);
hold on
if any(Valid)
    Lo = min([X(Valid); Y(Valid)]);
    Hi = max([X(Valid); Y(Valid)]);
    Pad = 0.05 * (Hi - Lo + eps);
    Lims = [Lo - Pad, Hi + Pad];
else
    Lims = [0 1];
end

if ~isempty(SamePeakRange) % edges of correlation
    plot(Lims, Lims - SamePeakRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
    plot(Lims, Lims + SamePeakRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
else % correlation
    plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
end

nBins = numel(AmplitudeThresholds) - 1;
for BinIdx = 1:nBins
    Subset = Amplitudes >= AmplitudeThresholds(BinIdx) & Amplitudes < AmplitudeThresholds(BinIdx+1);
    scatter(X(Subset), Y(Subset), 10, ...
        'MarkerEdgeColor', 'none', 'MarkerFaceColor', BinColors(BinIdx, :), 'MarkerFaceAlpha', .7, ...
        'DisplayName', BinLabels{BinIdx})
end
xlim(Lims)
ylim(Lims)
chART.set_axis_properties(PlotProps)
xlabel(XLabel)
ylabel(YLabel)

Xv = X(Valid);
Yv = Y(Valid);
if numel(Xv) > 2 && numel(unique(Xv)) > 1 && numel(unique(Yv)) > 1
    [R, p] = corr(Xv, Yv, 'Rows', 'complete');
    text(Lims(1)+.05*diff(Lims), Lims(2), {['R = ', r_string(R)]; ['p ', p_relation_string(p)]}, ...
        'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top')
end
end


function plot_icc_by_amplitude(Metadata1, Metadata2, BandName, StageName, Color, PlotProps, QuantileEdges)
% Metadata1 and 2 are already row-matched tables.
% AmplitudeEdges controls the x-axis binning; pass [] to compute from data.

Amplitudes1 = Metadata1.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes2 = Metadata2.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes  = mean([Amplitudes1(:), Amplitudes2(:)], 2, 'omitnan');

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName])(:);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName])(:);

RM = isnan(Frequencies1) | isnan(Frequencies2) | isnan(Amplitudes);
Frequencies1(RM) = [];
Frequencies2(RM) = [];
Amplitudes(RM)   = [];

if numel(Frequencies1) < 2 || numel(unique(Amplitudes)) < 2
    warning('plot_icc_by_amplitude:InsufficientData', ...
        'Not enough valid observations to calculate ICC by amplitude.')
    return
end

AmplitudeEdges = unique(quantile(Amplitudes, QuantileEdges));

Classes = discretize(Amplitudes, AmplitudeEdges);
nBins = numel(AmplitudeEdges) - 1;
BinCenters = AmplitudeEdges(1:end-1) + diff(AmplitudeEdges)/2;

AllICC = nan(3, nBins);
N = zeros(1, nBins);
Matrix = [Frequencies1, Frequencies2];

for BinIdx = 1:nBins
    Rows = Classes >= BinIdx;
    N(BinIdx) = nnz(Rows);
    if N(BinIdx) < 10;
        warning('not enough data for ICC')
        continue
    end
    [ICCValue, LowerCI, UpperCI] = ICC(Matrix(Rows, :), 'A-1', .05);
    AllICC(:, BinIdx) = [ICCValue; LowerCI; UpperCI];
end

ICCValues  = AllICC(1, :);
LowerError = max(0, ICCValues - AllICC(2, :));
UpperError = max(0, AllICC(3, :) - ICCValues);

hold on
errorbar(BinCenters, ICCValues, LowerError, UpperError, 'o', ...
    'Color', Color, 'MarkerFaceColor', Color, 'MarkerEdgeColor', Color, ...
    'LineWidth', PlotProps.Line.Width, 'MarkerSize', PlotProps.Scatter.Size, 'CapSize', 0)
chART.set_axis_properties(PlotProps)
xlabel('Peak amplitude (pp)')
ylabel('Frequency ICC')
xlim([AmplitudeEdges(1), AmplitudeEdges(end)])
axis tight
ylim([0 1])
end


function plot_example_spectrum(PeriodicStagePower, FrequenciesPeriodic, IotaPeak, Parameters, PlotProps)
% Draws panel A: all-channel REM spectra with annotated iota peak
% properties5

AmplitudeColor = chART.color_picker(1, '', 'olive');
BandwidthColor = chART.color_picker(1, '', 'orange');
PeakColor      = chART.color_picker(1, '', 'pink');

hold on
patch([Parameters.Bands.Iota(1) Parameters.Bands.Iota(2) Parameters.Bands.Iota(2) Parameters.Bands.Iota(1)], [0 0 2 2], ...
    select_band_colors({'Iota'}), 'FaceAlpha', 0.05, 'EdgeColor', 'none', 'HandleVisibility', 'off')
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, 5, :)), 'LineWidth', 1, 'Color', [.5 .5 .5 .05])
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(IotaPeak(5), 5, :)), 'LineWidth', PlotProps.Line.Width, 'Color', 'k')
plot([IotaPeak(1) IotaPeak(1)], [0 IotaPeak(2)], 'Color', AmplitudeColor, 'LineStyle', ':', 'LineWidth', 2)
plot([IotaPeak(1)-IotaPeak(3)/2, IotaPeak(1)+IotaPeak(3)/2], [IotaPeak(2) IotaPeak(2)]/2, 'Color', BandwidthColor, 'LineStyle', '-', 'LineWidth', 2)
scatter(IotaPeak(1), IotaPeak(2), 50, PeakColor, 'filled')
text(IotaPeak(1)-.05, IotaPeak(2)+.12, 'Frequency', ...
    'Color', PeakColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'right')
text(IotaPeak(1)+2, IotaPeak(2)*3/4, 'Amplitude', ...
    'Color', AmplitudeColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'left')
text(IotaPeak(1)+IotaPeak(3)/2+1, IotaPeak(2)/2, 'Bandwidth', ...
    'Color', BandwidthColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'left')
xlim([5 45])
ylim([0 1.4])
xlabel('Frequency (Hz)')
ylabel('Periodic power (pp)')
box off
chART.set_axis_properties(PlotProps)
end
