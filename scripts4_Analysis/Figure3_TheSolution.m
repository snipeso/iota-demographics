% Figure 2: iota peak detection properties, inter-session reliability, and
% prevalence by amplitude category.
% Suppl Fig 2-1: age and group distribution of the dataset.
% Inputs: AllStagePeaksByBand.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
IotaThresholds = Parameters.IotaThresholds;
IotaBinLabels = Parameters.IotaBinLabels;
ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

IotaBinLabels_pp = append(IotaBinLabels, ' pp');

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 2

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
PlotProps.Axes.yPadding = 20;
Grid = [2 5];

%%% amplitude bins for panels D-E (fewer bins than default for clarity)
AmplitudeColors = Parameters.AmplitudeColors;
nIotaBins = numel(IotaThresholds) - 1;

figure('Units','centimeters','Position',[0 0 32 14])

%%% A) peak property illustration on an example spectrum
[PeriodicStagePower, FrequenciesPeriodic, IotaPeak, MeanPower] = gather_panel_a_data(Paths, Parameters);

chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
plot_example_spectrum(PeriodicStagePower, FrequenciesPeriodic, IotaPeak, MeanPower, Parameters, PlotProps);


%%% B) amplitude histogram: alpha, sigma, iota
PlotBands = {'W_PeakAmplitude_Alpha', 'N2_PeakAmplitude_Sigma', 'R_PeakAmplitude_Iota'};
Legend = {'W alpha', 'N2 sigma', 'R iota'};
Colors = select_band_colors(extractAfter(PlotBands, '_PeakAmplitude_'));

chART.sub_plot([], Grid, [1, 2], [], true, 'B', PlotProps);
hold on
for BandIdx = 1:numel(PlotBands)
    histogram(MetadataUnique_OG.(PlotBands{BandIdx}), -.1:.1:2.2, 'FaceColor', Colors(BandIdx, :), 'EdgeColor', 'none')
end
chART.set_axis_properties(PlotProps)
xlabel('Peak amplitude (pp)')
ylabel('# participants')
legend(Legend, 'Location', 'northeast')
set(legend, 'itemtokensize', [10 10])


%%% C) ICC by amplitude: sigma and iota
AmplitudeEdges = 0:0.1:1.5;
chART.sub_plot([], Grid, [1, 3], [], true, 'C', PlotProps);
PlotProps.Scatter.Size = 3;
PlotProps.Line.Width = 1;
hold on
plot([.3 .3], [.45 1], ':', 'Color', [.5 .5 .5], 'LineWidth', 0.5, 'HandleVisibility', 'off')
plot_icc_by_amplitude(Metadata1, Metadata2, 'Sigma', 'N2', select_band_colors({'Sigma'}), PlotProps, AmplitudeEdges)
plot_icc_by_amplitude(Metadata1, Metadata2, 'Iota', 'R', select_band_colors({'Iota'}), PlotProps, AmplitudeEdges)
ylim([.45 1])
xticks(0:.2:1.4)
legend({'N2 sigma', 'R iota'}, 'Location', 'southeast')
set(legend, 'itemtokensize', [10 10])


%%% D) frequency consistency across two sessions, colored by amplitude
StageName = 'R';
BandName = 'Iota';
BandRange = 1; % Hz tolerance for calling it a "same peak"
Lims = Parameters.Bands.(BandName);

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);
Amplitudes = mean([Metadata1.([StageName, '_PeakAmplitude_', BandName]), Metadata2.([StageName, '_PeakAmplitude_', BandName])], 2, 'omitnan');
isMatch = abs(Frequencies2 - Frequencies1) <= BandRange*2;
valid = isfinite(Frequencies1) & isfinite(Frequencies2);

InRange = nan(nIotaBins, 1);
OutofRange = InRange;

chART.sub_plot([], Grid, [1, 4], [], true, 'D', PlotProps);
hold on
plot(Lims, Lims-BandRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
plot(Lims, Lims+BandRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')

for BinIdx = 1:nIotaBins
    Subset = Amplitudes >= IotaThresholds(BinIdx) & Amplitudes < IotaThresholds(BinIdx+1);
    scatter(Metadata1.([StageName, '_PeakFrequency_', BandName])(Subset), ...
        Metadata2.([StageName, '_PeakFrequency_', BandName])(Subset), 10, ...
        'MarkerEdgeColor', 'none', 'MarkerFaceColor', AmplitudeColors(BinIdx, :))
    InRange(BinIdx) = nnz(Subset & valid & isMatch);
    OutofRange(BinIdx) = nnz(Subset & valid & ~isMatch);
end
xlim(Lims)
ylim(Lims)
chART.set_axis_properties(PlotProps)
xlabel('Session 1 iota frequency (Hz)')
ylabel('Session 2 iota frequency (Hz)')
legend(IotaBinLabels_pp)
set(legend, 'itemtokensize', [5 5], 'location', 'southeast')


%%% E) count of participants with matching vs non-matching peaks per bin
chART.sub_plot([], Grid, [1, 5], [], true, 'E', PlotProps);
hold on
chART.plot.stacked_bars([InRange, OutofRange], 1:numel(InRange), [], {'Same peak', 'Different'}, PlotProps, chART.color_picker([1 2], '', 'pink'));
ylabel('# participants')
set(gca, 'XTickLabelRotation', 30)

BothNan = isnan(Frequencies1) & isnan(Frequencies2);
OneNan = xor(isnan(Frequencies2), isnan(Frequencies1));
BothNanTot = nnz(BothNan);
OneNanTot = nnz(OneNan);
Bars = chART.plot.stacked_bars([BothNanTot, OneNanTot], 0, [], {}, PlotProps, chART.color_picker([1 2], '', 'gray'));
Bars(1).HandleVisibility = 'off';
Bars(2).HandleVisibility = 'off';
xticks(0:numel(IotaBinLabels))
xticklabels([, 'No peak', IotaBinLabels])

%%% percent-in-range text inside bars
Total = InRange + OutofRange;
PercentInRange = 100 * InRange ./ Total;
NanTotal = BothNanTot + OneNanTot;
PercentBothNan = 100 * BothNanTot / NanTotal;
TextX = [0, 1:nIotaBins];
TextPercent = [PercentBothNan; PercentInRange];
TextTotal = [NanTotal; Total];

for BinIdx = 1:numel(TextX)
    if TextTotal(BinIdx) == 0; continue; end
    text(TextX(BinIdx), 6, [num2str(round(TextPercent(BinIdx))), '%'], ...
        'Color', 'w', 'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.LegendSize, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle')
end




%%% F) pie chart of participants by amplitude category
MetadataUnique = MetadataUnique_OG;
SizeLabels = [{'No peak'}, IotaBinLabels_pp];
SizeColors = [[.5 .5 .5]; AmplitudeColors];
SizeIndex = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
Size = repmat(SizeLabels(1), size(SizeIndex));
for BinIdx = 1:nIotaBins
    Size(SizeIndex == BinIdx) = SizeLabels(BinIdx + 1);
end
MetadataUnique.Size = categorical(Size, SizeLabels);

chART.sub_plot([], Grid, [2, 1], [], true, 'F', PlotProps); axis off
chART.sub_plot([], Grid, [2, 1], [], false, '', PlotProps);
plot_category_pie(MetadataUnique.Size, SizeLabels, SizeColors, PlotProps)
axis tight


%%% G) example spectra for each amplitude category
YLim = [-.1 .8];

chART.sub_plot([], Grid, [2, 2], [], true, 'G', PlotProps); axis off;
chART.sub_plot([], Grid, [2, 2], [], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, 'Specparam', 'SleepLearning', 'P130_SleepLearning_Session2.mat');
plot_all_REM_power(Filepath, Metadata, [.5 .5 .5], Parameters, PlotProps);
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
ylim(YLim)
title(SizeLabels{1})

chART.sub_plot([], Grid, [2, 3], [], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, 'Specparam', 'SleepLearning', 'P118_SleepLearning_Session2.mat');
plot_all_REM_power(Filepath, Metadata, AmplitudeColors(1, :), Parameters, PlotProps);
xlabel('Frequency (Hz)')
ylim(YLim)
title(SizeLabels{2})

chART.sub_plot([], Grid, [2, 4], [], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, 'Specparam', 'EPISL', 'P204_EPISL_Session1.mat');
plot_all_REM_power(Filepath, Metadata, AmplitudeColors(2, :), Parameters, PlotProps);
xlabel('Frequency (Hz)')
ylim(YLim)
title(SizeLabels{3})

chART.sub_plot([], Grid, [2, 5], [], true, '', PlotProps);
Filepath = fullfile(Paths.Processed, 'Specparam', 'BMS', 'P070_BMS_Session2.mat');
plot_all_REM_power(Filepath, Metadata, AmplitudeColors(3, :), Parameters, PlotProps);
xlabel('Frequency (Hz)')
ylim(YLim)
title(SizeLabels{4})

chART.save_figure('Figure2_TheSolution.tif', ResultsFolder, PlotProps)

%% likelihood of frequency match for low-amplitude subset

clc

%%% stats
Stats = unpaired_ttest(Amplitudes(OneNan), Amplitudes(valid), Parameters.Stats);
disp(['Amplitude difference for one-NaN vs no-NaN sessions: p = ', num2str(Stats.p, '%.3g'), ...
    ', Cohen''s d = ', num2str(Stats.cohenD, '%.2f'), ...
    ', one-NaN mean +/- SD = ', num2str(Stats.mean1, '%.2f'), ' +/- ', num2str(Stats.std1, '%.2f'), ...
    ' (N = ', num2str(OneNanTot, '%.0f'), '), no-NaN mean +/- SD = ', ...
    num2str(Stats.mean2, '%.2f'), ' +/- ', num2str(Stats.std2, '%.2f'), ...
    ' (N = ', num2str(nnz(valid), '%.0f'), ')'])

out = bootstrap_within_diff(Frequencies1, Frequencies2, BandRange*2);
disp([BandName, ' ', StageName, ' proportion in range across all participants: ', ...
    num2str(out.obsProp, '%.2f'), '; chance = ', num2str(out.chanceLevel, '%.2f'), ...
    ' [', num2str(out.ci95(1), '%.2f'), '-', num2str(out.ci95(2), '%.2f'), ']', ...
    ' (p=', num2str(out.p_ge, '%.3f'), '; n=', num2str(out.n), ')'])


SubsetLow = Amplitudes < IotaThresholds(2);
out_low = bootstrap_within_diff(Frequencies1(SubsetLow), Frequencies2(SubsetLow), BandRange*2);
disp([BandName, ' ', StageName, ' subset < ', num2str(IotaThresholds(2)), ' pp proportion in range: ', ...
    num2str(out_low.obsProp, '%.2f'), '; chance = ', num2str(out_low.chanceLevel, '%.2f'), ...
    ' [', num2str(out_low.ci95(1), '%.2f'), '-', num2str(out_low.ci95(2), '%.2f'), ']', ...
    ' (p=', num2str(out_low.p_ge, '%.3f'), '; n=', num2str(out_low.n), ')'])


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 2-1: dataset demographics

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [1 1];

figure('Units','centimeters','Position',[0 0 10 10])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
hold on
histogram(MetadataUnique_OG.Age(strcmp(MetadataUnique_OG.Lab, {'Providence'})), 3:2:70, 'EdgeColor', 'none', 'FaceColor', [0.6 .6 .6])
histogram(MetadataUnique_OG.Age(strcmp(MetadataUnique_OG.Lab, 'KISPI') & strcmp(MetadataUnique_OG.Group, 'HC')), 3:2:70, 'EdgeColor', 'none', 'FaceColor', [0.4 .4 .4])
histogram(MetadataUnique_OG.Age(strcmp(MetadataUnique_OG.Lab, 'NIN') & strcmp(MetadataUnique_OG.Group, 'HC')), 3:2:70, 'EdgeColor', 'none', 'FaceColor', [.2 .2 .2])
histogram(MetadataUnique_OG.Age(strcmp(MetadataUnique_OG.Lab, 'KISPI') & strcmp(MetadataUnique_OG.Group, 'ADHD')), 3:2:70, 'EdgeColor', 'none', 'FaceColor', chART.color_picker(1, '', 'red'), 'FaceAlpha', 1)
histogram(MetadataUnique_OG.Age(strcmp(MetadataUnique_OG.Lab, 'NIN') & strcmp(MetadataUnique_OG.Group, 'insomnia')), 3:2:70, 'EdgeColor', 'none', 'FaceColor', chART.color_picker(1, '', 'yellow'), 'FaceAlpha', 0.6)
chART.set_axis_properties(PlotProps)
legend({'Providence healthy', 'Zurich healthy', 'Amsterdam healthy', 'ADHD', 'insomnia'})
set(legend, 'itemtokensize', [10 10])
xlabel('Age (y)')
chART.save_figure('SupplFig2-1_TheData.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [PeriodicStagePower, FrequenciesPeriodic, IotaPeak, MeanPower] = gather_panel_a_data(Paths, Parameters)
% Loads and preprocesses the example recording for panel A.
% Preprocessing matches Analysis2's remove_recording_artefacts pipeline.

load(fullfile(Paths.Processed, "Specparam/", 'BMS', 'P040_BMS_Session1.mat'), ...
    'EpochPower', 'Scoring', 'ScoringIndexes', 'Frequencies', 'Artefacts', 'Chanlocs')

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
EpochPower = EpochPower(KeepChannels, :, :);

[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power( ...
    EpochPower, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
PeriodicStagePower = PeriodicStagePower + .05; % little bump upward just for pretty plotting

PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FrequenciesPeriodic, Parameters.Bands);
BandLabels = fieldnames(Parameters.Bands);
IotaPeak = squeeze(PeaksByStageByBand(5, strcmp(BandLabels, 'Iota'), :));
MeanPower = squeeze(PeriodicStagePower(IotaPeak(end), :, :));
end


function plot_icc_by_amplitude(Metadata1, Metadata2, BandName, StageName, Color, PlotProps, AmplitudeEdges)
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

if isempty(AmplitudeEdges)
    AmplitudeEdges = unique(quantile(Amplitudes, 0:0.05:1));
end

Classes = discretize(Amplitudes, AmplitudeEdges);
nBins = numel(AmplitudeEdges) - 1;
BinCenters = AmplitudeEdges(1:end-1) + diff(AmplitudeEdges)/2;

AllICC = nan(7, nBins);
N = zeros(1, nBins);
Matrix = [Frequencies1, Frequencies2];

for BinIdx = 1:nBins
    Rows = Classes >= BinIdx;
    N(BinIdx) = nnz(Rows);
    if N(BinIdx) < 2; continue; end
    [ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix(Rows, :), 'A-1', .05);
    AllICC(:, BinIdx) = [ICCValue; LowerCI; UpperCI; FValue; DF1; DF2; PValue];
end
disp(N)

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


function plot_example_spectrum(PeriodicStagePower, FrequenciesPeriodic, IotaPeak, MeanPower, Parameters, PlotProps)
% Draws panel A: all-channel REM spectra with annotated iota peak properties.

AmplitudeColor = chART.color_picker(1, '', 'yellow');
BandwidthColor = chART.color_picker(1, '', 'blue');
PeakColor      = chART.color_picker(1, '', 'pink');

hold on
patch([Parameters.Bands.Iota(1) Parameters.Bands.Iota(2) Parameters.Bands.Iota(2) Parameters.Bands.Iota(1)], [0 0 1 1], ...
    Parameters.Colors.IotaPatch, 'FaceAlpha', 0.05, 'EdgeColor', 'none', 'HandleVisibility', 'off')
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, 5, :)), 'LineWidth', 1, 'Color', [.5 .5 .5 .05])
plot(FrequenciesPeriodic, MeanPower(5, :), 'LineWidth', PlotProps.Line.Width, 'Color', 'k')
plot([IotaPeak(1) IotaPeak(1)], [0 IotaPeak(2)], 'Color', AmplitudeColor, 'LineStyle', ':', 'LineWidth', 2)
plot([IotaPeak(1)-IotaPeak(3)/2, IotaPeak(1)+IotaPeak(3)/2], [IotaPeak(2) IotaPeak(2)]/2, 'Color', BandwidthColor, 'LineStyle', '-', 'LineWidth', 2)
scatter(IotaPeak(1), IotaPeak(2), 50, PeakColor, 'filled')
text(IotaPeak(1), IotaPeak(2)+.07, 'Peak frequency', ...
    'Color', PeakColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'left')
text(IotaPeak(1)+2, IotaPeak(2)*3/4, 'Amplitude', ...
    'Color', AmplitudeColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'left')
text(IotaPeak(1)+IotaPeak(3)/2+1, IotaPeak(2)/2, 'Bandwidth', ...
    'Color', BandwidthColor, 'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', 'left')
xlim([2 45])
ylim([0 .9])
xlabel('Frequency (Hz)')
ylabel('Periodic power (pp)')
box off
chART.set_axis_properties(PlotProps)
end
