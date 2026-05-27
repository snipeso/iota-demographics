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
IotaThresholds =  [-inf .3 inf ];
IotaBinLabels ={ '< 0.3', '> 0.3'};
BandRange = 1; % Hz: |f1 - f2| <= BandRange counts as the "same peak"
               % across sessions. Used by both Fig 3F (figure_consistency_data)
               % and the 3.1 stats block (bootstrap_within_diff).

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

IotaBinLabels_pp = append(IotaBinLabels, ' pp');

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'AllPeriodicSpectra', 'AllPeriodicPeaks', 'FrequenciesPeriodic', 'Chanlocs')

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata, true, 'Sessions');

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 2

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 10;
PlotProps.Axes.yPadding = 20;

AmplitudeColors = [[.8 .8 .8]; flip(chART.color_picker([1, numel(IotaThresholds)-1], '', 'pink'))];


Grid = [2, 4];

%%% amplitude bins for panels D-E (fewer bins than default for clarity)
nIotaBins = numel(IotaThresholds) - 1;

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 14])

%%% A) peak property illustration on an example spectrum
[PeriodicStagePower, FrequenciesPeriodic, IotaPeak] = gather_panel_a_data(AllPeriodicSpectra, AllPeriodicPeaks, FrequenciesPeriodic, Metadata, Parameters);

chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
plot_example_spectrum(PeriodicStagePower, FrequenciesPeriodic, IotaPeak, Parameters, PlotProps);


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
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)


%%% C) ICC by amplitude: sigma and iota
chART.sub_plot([], Grid, [1, 3], [], true, 'C', PlotProps);
PlotProps.Scatter.Size = 3;
PlotProps.Line.Width = 1;
hold on
plot([.3 .3], [.45 1], ':', 'Color', [.5 .5 .5], 'LineWidth', 0.5, 'HandleVisibility', 'off')
plot_icc_by_amplitude(Metadata1, Metadata2, 'Sigma', 'N2', select_band_colors({'Sigma'}), PlotProps, 0:0.1:1)
plot_icc_by_amplitude(Metadata1, Metadata2, 'Iota', 'R', select_band_colors({'Iota'}), PlotProps, 0:0.1:1)
ylim([.45 1])
xticks(0:.2:1.4)
legend({'N2 sigma', 'R iota'}, 'Location', 'southeast')
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)


%%% D) example spectrum at ~0.3 pp (standard iota pink, no shades)
StageName = 'R';
BandName = 'Iota';
Lims = Parameters.Bands.(BandName);


ExampleFiles = flip({

 'P172_BMSAdults_Session1.mat';
'P076_BMSSL_Session1.mat'; % 'P204_EPISL_Session2.mat';
  'P002_ADHD_Session1.mat'; % 'ercp1152_ercp_Session1.mat'; ...
    'P066_BMS_Session2.mat'});
IotaPinks = chART.color_picker(numel(ExampleFiles)+1, '', 'pink');

chART.sub_plot([], Grid, [1, 4], [], true, 'D', PlotProps);
hold on
for ExampleIdx = 1:numel(ExampleFiles)
ExampleFile =ExampleFiles{ExampleIdx}; % participant with peak amplitude near 0.3 pp
Parts = strsplit(ExampleFile, '_');
RowIdx = strcmp(Metadata.Dataset, Parts{2}) & strcmp(Metadata.Participant, Parts{1}) & Metadata.Session==str2double(extractBetween(Parts{3}, 'Session', '.'));
RecIdx = Metadata.RecordingIndex(RowIdx);

Channel =  Metadata.R_PeakChannel_Iota(RowIdx);
Peak =  Metadata.R_PeakAmplitude_Iota(RowIdx);
 plot(FrequenciesPeriodic, squeeze(AllPeriodicSpectra(RecIdx, Channel, 5, :)), 'Color', IotaPinks(ExampleIdx, :), 'LineWidth', 2, 'DisplayName',[num2str(round(Peak, 2)), 'pp'])

end
chART.set_axis_properties(PlotProps)
legend
set(legend, 'ItemTokenSize', [10 10])
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
ylim([-.05 1.21])
xlim([25 40])


%%% E) night-to-night consistency: frequency, amplitude, bandwidth (cols 1-3 of row 2)
Grid = [2 5];

[Frequencies1, Frequencies2, Amplitudes, InRange, OutofRange] = frequency_consistency_data( ...
    Metadata1, Metadata2, StageName, BandName, BandRange, IotaThresholds);

NightMeasures = {'PeakFrequency', 'PeakAmplitude', 'PeakBandwidth'};
NightTitles = {'Frequency', 'Amplitude', 'Bandwidth'};
NightXLabels = {'Night 1 frequency (Hz)', 'Night 1 amplitude (pp)', 'Night 1 bandwidth (Hz)'};
NightYLabels = {'Night 2 frequency (Hz)', 'Night 2 amplitude (pp)', 'Night 2 bandwidth (Hz)'};

% per-participant mean iota amplitude across nights drives the split shading
MeanIotaAmp = mean([Metadata1.([StageName, '_PeakAmplitude_', BandName]), ...
    Metadata2.([StageName, '_PeakAmplitude_', BandName])], 2, 'omitnan');
NightShadeColors = AmplitudeColors(2:end, :); % same 2 pink shades used in original D

for MeasureIdx = 1:numel(NightMeasures)
    Letter = ''; if MeasureIdx == 1; Letter = 'E'; end
    chART.sub_plot([], Grid, [2, MeasureIdx], [], true, Letter, PlotProps);
    Col = [StageName, '_', NightMeasures{MeasureIdx}, '_', BandName];
    X = Metadata1.(Col);
    Y = Metadata2.(Col);
    if MeasureIdx == 1
        SamePeakRange = BandRange; % only meaningful for the frequency panel
    else
        SamePeakRange = [];
    end
    plot_night_consistency(X, Y, MeanIotaAmp, IotaThresholds, NightShadeColors, IotaBinLabels_pp, ...
        NightTitles{MeasureIdx}, NightXLabels{MeasureIdx}, NightYLabels{MeasureIdx}, PlotProps, SamePeakRange)
end

%%% F) count of participants with matching vs non-matching peaks per bin (col 4 of row 2)
chART.sub_plot([], Grid, [2, 4], [], true, 'F', PlotProps);
plot_peakfrequency_match_counts(InRange, OutofRange, Frequencies1, Frequencies2, IotaBinLabels, PlotProps);

%%% G) pie chart of participants by amplitude category (col 5 of row 2)
MetadataUnique = MetadataUnique_OG;
SizeLabels = [{'No peak'}, IotaBinLabels_pp];
SizeColors = AmplitudeColors;  % [gray; bin1_pink; bin2_pink] — gray already in AmplitudeColors
SizeIndex = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
Size = repmat(SizeLabels(1), size(SizeIndex));
for BinIdx = 1:nIotaBins
    Size(SizeIndex == BinIdx) = SizeLabels(BinIdx + 1);
end
MetadataUnique.Size = categorical(Size, SizeLabels);

chART.sub_plot([], Grid, [2, 5], [], true, 'G', PlotProps); axis off
chART.sub_plot([], Grid, [2, 5], [], false, '', PlotProps);
plot_category_pie(MetadataUnique.Size, SizeLabels, SizeColors, PlotProps)
axis tight

chART.save_figure('Figure3_TheSolution.tif', MainResultsFolder, PlotProps)

%% 3.1 Iota as a marker of REM sleep -- detection & ICC (Fig 3)
% Stats matching the Fig 3 paragraphs in section 3.1 of the paper.
% Reuses Metadata1, Metadata2, MetadataUnique_OG, Frequencies1,
% Frequencies2, Amplitudes from the main figure block above. BandRange
% sets the "same peak" tolerance (|f1 - f2| <= BandRange Hz).

section_header('3.1 Iota as a marker of REM sleep -- detection & ICC (Fig 3)')

NightMeasureLabels = {'frequency', 'amplitude', 'bandwidth'};

%%% Wake vs REM iota frequency: correlation + paired t-test
% --- new (paragraph 2 of section 3.1: "Wake and REM sleep iota peaks
% are correlated", "wake iota peaks are regularly slower than in REM
% sleep also within-subjects").
WFreq = MetadataUnique_OG.W_PeakFrequency_Iota;
RFreq = MetadataUnique_OG.R_PeakFrequency_Iota;
ValidWR = isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));


%%% Night-to-night Pearson correlations for frequency, amplitude, bandwidth
% --- new (corner_corr is currently inline inside the plot helper, not
% returned for reuse).
FragNight = cell(1, numel(NightMeasures));
for MeasureIdx = 1:numel(NightMeasures)
    Col = [StageName, '_', NightMeasures{MeasureIdx}, '_', BandName];
    X = Metadata1.(Col);
    Y = Metadata2.(Col);
    ValidPair = isfinite(X) & isfinite(Y);
    [r, p] = corr(X(ValidPair), Y(ValidPair));
    FragNight{MeasureIdx} = corr_fragment(r, p, nnz(ValidPair));
end

%%% ICC for iota peak frequency (above-threshold peaks only) and N2 sigma
% --- moved from Stats1.m. Anchors the Fig 3C claim that iota ICC > .9
% up to 0.3 pp, and the > .9 sigma reference.
IotaMatrix = [Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota];
IotaAmpMask = Metadata1.R_PeakAmplitude_Iota >= Parameters.AmplitudeThreshold & ...
              Metadata2.R_PeakAmplitude_Iota >= Parameters.AmplitudeThreshold;
IotaMatrix(any(isnan(IotaMatrix), 2) | ~IotaAmpMask, :) = [];
[iccIota, lowIota, upIota] = ICC(IotaMatrix, 'A-1', .05);
FragICCIota = icc_fragment(iccIota, [lowIota, upIota]);

SigmaMatrix = [Metadata1.N2_PeakFrequency_Sigma, Metadata2.N2_PeakFrequency_Sigma];
SigmaMatrix(any(isnan(SigmaMatrix), 2), :) = [];
[iccSigma, lowSigma, upSigma] = ICC(SigmaMatrix, 'A-1', .05);
FragICCSigma = icc_fragment(iccSigma, [lowSigma, upSigma]);

%%% Bootstrap: low-amplitude peaks match frequency above chance
% --- new (uncommented from prior commented stats; replaces the
% explicit "TODO" in the paper's Fig 3F paragraph).
SubsetLow   = Amplitudes < Parameters.AmplitudeThreshold;
BootLow     = bootstrap_within_diff(Frequencies1(SubsetLow), Frequencies2(SubsetLow), BandRange);
BootAll     = bootstrap_within_diff(Frequencies1, Frequencies2, BandRange);
FragBootAll = bootstrap_within_fragment(BootAll);
FragBootLow = bootstrap_within_fragment(BootLow);

%%% Fragments (drop into paper prose):
fprintf('Wake vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);
fprintf('Wake vs REM iota peak frequency paired t-test (Wake minus REM):\n  %s\n', FragWRPaired);
fprintf('Night-to-night Pearson correlations (REM iota, both nights detected):\n');
fprintf('  %s: %s\n', NightMeasureLabels{1}, FragNight{1});
fprintf('  %s: %s\n', NightMeasureLabels{2}, FragNight{2});
fprintf('  %s: %s\n', NightMeasureLabels{3}, FragNight{3});
fprintf('ICC across two sessions, REM iota peak frequency (both nights >= %.1f pp):\n  %s\n', ...
    Parameters.AmplitudeThreshold, FragICCIota);
fprintf('ICC across two sessions, N2 sigma peak frequency (reference):\n  %s\n', FragICCSigma);
fprintf('Bootstrap, same-peak window = %.1f Hz, all peaks detected in both sessions:\n  %s\n', ...
    BandRange, FragBootAll);
fprintf('Bootstrap, same-peak window = %.1f Hz, low-amplitude subset (< %.1f pp):\n  %s (%s)\n', ...
    BandRange, Parameters.AmplitudeThreshold, FragBootLow, sig_phrase(BootLow.p_ge));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 2-1: dataset demographics

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [1 1];

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width/3 7])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);

DemoEdges = 3:2:71;
DemoCenters = DemoEdges(1:end-1) + diff(DemoEdges)/2;
DemoMasks = { ...
    strcmp(MetadataUnique_OG.Lab, 'KISPI') & strcmp(MetadataUnique_OG.Group, 'HC'); ...
    strcmp(MetadataUnique_OG.Lab, 'NIN')   & strcmp(MetadataUnique_OG.Group, 'HC'); ...
    strcmp(MetadataUnique_OG.Lab, 'KISPI') & strcmp(MetadataUnique_OG.Group, 'ADHD'); ...
    strcmp(MetadataUnique_OG.Lab, 'NIN')   & strcmp(MetadataUnique_OG.Group, 'insomnia')};
DemoLabels = {'Zurich healthy', 'Amsterdam healthy', 'ADHD', 'insomnia'};
DemoColors = [0.4 .4 .4; .2 .2 .2; chART.color_picker(1, '', 'red'); chART.color_picker(1, '', 'yellow')];

DemoCounts = zeros(numel(DemoCenters), numel(DemoMasks));
for GroupIdx = 1:numel(DemoMasks)
    DemoCounts(:, GroupIdx) = histcounts(MetadataUnique_OG.Age(DemoMasks{GroupIdx}), DemoEdges);
end

Bars = bar(DemoCenters, DemoCounts, 'stacked', 'EdgeColor', 'none', 'BarWidth', 1);
for GroupIdx = 1:numel(Bars)
    Bars(GroupIdx).FaceColor = DemoColors(GroupIdx, :);
end
chART.set_axis_properties(PlotProps)
legend(DemoLabels)
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
xlabel('Age (y)')
ylabel('# participants')
chART.save_figure('SupplFig3-1_TheData.tif', SupplResultsFolder, PlotProps)



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [PeriodicStagePower, FrequenciesPeriodic, IotaPeak] = gather_panel_a_data(AllPeriodicSpectra, AllPeriodicPeaks, FrequenciesPeriodic, Metadata, Parameters)
% Extracts pre-computed periodic spectra and peak info for the panel A example (P040 BMS Session1).

BandLabels = fieldnames(Parameters.Bands);
RowMask = strcmp(Metadata.Dataset, 'BMS') & strcmp(Metadata.Participant, 'P040') & Metadata.Session==1;
RecIdx = Metadata.RecordingIndex(RowMask);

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
chART.plot.stacked_bars([InRange, OutofRange], 1:numel(InRange), [], {'Same peak', 'Different'}, PlotProps, chART.color_picker([1 2], '', 'pink'));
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


function plot_night_consistency(X, Y, Amplitudes, AmplitudeThresholds, BinColors, BinLabels, Title, XLabel, YLabel, PlotProps, SamePeakRange)
% Scatter of night 1 vs night 2 values for a single peak metric, colored by
% per-participant mean iota amplitude bin. Adds identity line and a
% corner-correlation annotation (computed across all valid points).
% SamePeakRange (optional): when non-empty, adds two dotted lines at
% y = x +/- SamePeakRange marking the "same peak" tolerance band.

if nargin < 11; SamePeakRange = []; end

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
plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
if ~isempty(SamePeakRange)
    plot(Lims, Lims - SamePeakRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
    plot(Lims, Lims + SamePeakRange, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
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

if nnz(Valid) > 2 && numel(unique(X(Valid))) > 1 && numel(unique(Y(Valid))) > 1
    [R, p] = corr(X(Valid), Y(Valid), 'Rows', 'complete');
    RStr = regexprep(sprintf('%.2f', R), '^(-?)0\.', '$1.');
    if p < .001
        PStr = 'p<.001';
    else
        PStr = ['p=', regexprep(sprintf('%.3f', p), '^0\.', '.')];
    end
    text(Lims(1)+.05*diff(Lims), Lims(2), {['R=', RStr]; PStr}, ...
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

AllICC = nan(7, nBins);
N = zeros(1, nBins);
Matrix = [Frequencies1, Frequencies2];

for BinIdx = 1:nBins
    Rows = Classes >= BinIdx;
    N(BinIdx) = nnz(Rows);
    if N(BinIdx) < 10;
        warning('not enough data for ICC')
        continue
    end
    [ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix(Rows, :), 'A-1', .05);
    AllICC(:, BinIdx) = [ICCValue; LowerCI; UpperCI; FValue; DF1; DF2; PValue];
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
% Draws panel A: all-channel REM spectra with annotated iota peak properties.

AmplitudeColor = chART.color_picker(1, '', 'yellow');
BandwidthColor = chART.color_picker(1, '', 'blue');
PeakColor      = chART.color_picker(1, '', 'pink');

hold on
patch([Parameters.Bands.Iota(1) Parameters.Bands.Iota(2) Parameters.Bands.Iota(2) Parameters.Bands.Iota(1)], [0 0 1 1], ...
    select_band_colors({'Iota'}), 'FaceAlpha', 0.05, 'EdgeColor', 'none', 'HandleVisibility', 'off')
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, 5, :)), 'LineWidth', 1, 'Color', [.5 .5 .5 .05])
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(IotaPeak(5), 5, :)), 'LineWidth', PlotProps.Line.Width, 'Color', 'k')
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
