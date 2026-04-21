clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load in analyses on preprocessed data
CacheName = 'AllStagePeaks.mat';
load(fullfile(CacheDir, CacheName), 'ScoringLabels', 'ScoringIndexes', 'AllPeriodicPeaksWithHarmonics', 'MatchHarmonics', 'AllPeriodicPeaks')

MatchHarmonics = fix_nin_sessions(MatchHarmonics);
UniqueMatched = unique_metadata(MatchHarmonics);
nStages = numel(ScoringIndexes);


PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 1;
PlotProps.Scatter.Alpha = .1;
Grid = [1, nStages+1];

XLim = [2 45];
CLims = [6 60];
YLims = [0 25];
SLims = [.001 max(AllPeriodicPeaksWithHarmonics.Amplitude)];
SLims = [min(AllPeriodicPeaksWithHarmonics.Amplitude) max(AllPeriodicPeaksWithHarmonics.Amplitude)];



figure('Units','centimeters', 'Position', [0 0 30 8])
for ScoringIdx = 1:numel(ScoringIndexes)

    PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(ScoringIdx) &...
        AllPeriodicPeaks.Session==1, ...
        :), 'Age', 'descend'); % sort by age so that the rarer adults are on top

    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;

    chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, '', PlotProps);
    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);

    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx>1
        ylabel('')
    end
end

PlotProps.Colorbar.Location = 'west';
chART.sub_plot([], Grid, [1, nStages+1], [], true, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);
chART.set_axis_properties(PlotProps)


chART.save_figure('Figure3_harmonics.tif', ResultsFolder, PlotProps)

%% Suppl figure

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Scatter.Alpha = .1;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 20;
Grid = [4, nStages+1];

XLim = [2 45];
CLims = [6 60];
YLims = [0 25];
SLims = [.001 max(AllPeriodicPeaksWithHarmonics.Amplitude)];
SLims = [min(AllPeriodicPeaksWithHarmonics.Amplitude) max(AllPeriodicPeaksWithHarmonics.Amplitude)];


figure('Units','centimeters', 'Position', [0 0 30 26])
for ScoringIdx = 1:numel(ScoringIndexes)

    % PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(ScoringIdx) &...
    % AllPeriodicPeaks.Session==1, ...
    % :), 'Age', 'descend'); % sort by age so that the rarer adults are on top

    PP = sortrows(AllPeriodicPeaksWithHarmonics(AllPeriodicPeaksWithHarmonics.Stage==ScoringIndexes(ScoringIdx) &...
        AllPeriodicPeaksWithHarmonics.Session==1, ...
        :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;

    if ScoringIdx==1
        Letter = 'A';
    else
        Letter = '';
    end
    chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, Letter, PlotProps);
    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);

    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx>1
        ylabel('')
    end
end

PlotProps.Colorbar.Location = 'west';
chART.sub_plot([], Grid, [1, nStages+1], [], true, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);
chART.set_axis_properties(PlotProps)

%%% B: harmonics correlation
StageColors = oscip.plot.get_stage_colors(ScoringIndexes);
TrendColor = [0 0 0];
for ScoringIdx = 1:numel(ScoringIndexes)

    if ScoringIdx==1
        Letter = 'B';
    else
        Letter = '';
    end

    X = MatchHarmonics.([ScoringLabels{ScoringIdx}, '_Frequency_Lower']);
    Y = MatchHarmonics.([ScoringLabels{ScoringIdx}, '_Frequency_Iota']);
    S = chART.mat2gray(MatchHarmonics.([ScoringLabels{ScoringIdx}, '_Amplitude_Lower']), [1 30]);
    % C = Colors(StageIdx, :);
    C = MatchHarmonics.Age;
    chART.sub_plot([], Grid, [2, ScoringIdx], [], 1, Letter, PlotProps);

    hold on
    plot([8 13], [8 14]*3, 'Color', TrendColor, 'LineWidth', 1)
    plot([12 20], [12 20]*2, 'Color', TrendColor, 'LineWidth', 1)
    chART.set_axis_properties(PlotProps)

    scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4)
    xlim([8 20])
    ylim(Bands.Iota)
    xlabel(['Main ', ScoringLabels{ScoringIdx} ' peak (Hz)'])
    clim(CLims)

    if ScoringIdx == 1
        ylabel('Iota peak (Hz)')
    end
end



%%% C: plot distribution of peak amplitudes


Parameters.IotaThresholds = [-inf, -1, 0.1, 0.3 inf];
Parameters.IotaBinLabels = {'no peak',  '< 0.1 pp', '0.1-0.3 pp', '>0.3 pp' };

Band = 'Iota';
AgeBins = [0 12 20 30 55 70.1];
HarmonicRange = 2;
StageColorNames = {'purple', 'blue', 'green', 'red', 'yellow'};
HarmonicLabels = {'Harmonic'};
HarmonicColors = [.55 .55 .55];
IotaClassLabels = [HarmonicLabels, Parameters.IotaBinLabels];
LegendColors = [];

for ScoringIdx = 1:nStages
    if ScoringIdx == 1
        Letter = 'C';
    else
        Letter = '';
    end

    MU = UniqueMatched;
    AmplitudeColumn = [ScoringLabels{ScoringIdx}, '_Amplitude_Iota'];
    MU.(AmplitudeColumn)(isnan(MU.(AmplitudeColumn))) = -2;
    MU.IotaClass = categorical(1 + discretize(MU.(AmplitudeColumn), Parameters.IotaThresholds));

    HarmonicClass = 1;

    Frequencies1 = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Iota']);
    FrequenciesLower = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Lower']);
    Amplitudes1 = MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Iota']);
    AmplitudesLower = MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Lower']);

    isHarmonic = ...
        (abs(FrequenciesLower*2 - Frequencies1) <= HarmonicRange | ...
        abs(FrequenciesLower*3 - Frequencies1) <= HarmonicRange) & ...
        AmplitudesLower >= Amplitudes1;

    MU.IotaClass(isHarmonic) = categorical(HarmonicClass);

    % IotaColors = flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)], '', StageColorNames{ScoringIdx}));
    IotaColors = flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)], '', 'pink'));
    BarColors = [HarmonicColors; IotaColors];
    BarColors(2, :) = [.95 .95 .95];
    if isempty(LegendColors)
        LegendColors = BarColors;
    end

    chART.sub_plot([], Grid, [3, ScoringIdx], [], true, Letter, PlotProps);
    stacked_bars_by_age(MU, 'IotaClass', IotaClassLabels, BarColors, PlotProps, AgeBins)
    legend off
end

chART.sub_plot([], Grid, [3, nStages+1], [], false, '', PlotProps);
hold on
LegendHandles = gobjects(numel(IotaClassLabels), 1);
for LabelIdx = 1:numel(IotaClassLabels)
    LegendHandles(LabelIdx) = patch(nan, nan, LegendColors(LabelIdx, :), ...
        'EdgeColor', 'none', 'DisplayName', IotaClassLabels{LabelIdx});
end
chART.set_axis_properties(PlotProps)
axis off
legend(LegendHandles, IotaClassLabels)
set(legend, 'itemtokensize', [10 10], 'location', 'northwest')


%%% D


for ScoringIdx = 1:nStages-1
    if ScoringIdx == 1
        Letter = 'D';
    else
        Letter = '';
    end

    MU = UniqueMatched;
    C = MU.Age;
    X = MU.R_Frequency_Iota;
    Y = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Iota']);
    S = mat2gray(MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Iota']), [1 30]);
    chART.sub_plot([], Grid, [4, ScoringIdx], [], true, Letter, PlotProps);

    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', TrendColor, 'LineWidth', 1)
    scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4)
    chART.set_axis_properties(PlotProps)
    xlim(Bands.Iota)
    ylim(Bands.Iota)
    xlabel('R iota frequency (Hz)')
    ylabel([ScoringLabels{ScoringIdx}, ' iota frequency (Hz)'])
    clim(CLims)

    Valid = ~isnan(X) & ~isnan(Y);
    XValid = X(Valid);
    YValid = Y(Valid);
    if numel(XValid) > 2 && numel(unique(XValid)) > 1 && numel(unique(YValid)) > 1
        R = corr(XValid, YValid, 'Rows', 'complete');
        RString = num2str(R, '%.2f');
        RString = replace(RString, '0.', '.');
        XLims = xlim;
        YLimsCurrent = ylim;
        text(XLims(1), YLimsCurrent(2), ['R=', RString], ...
            'FontName', PlotProps.Text.FontName, ...
            'FontSize', PlotProps.Text.AxisSize, ...
            'HorizontalAlignment', 'left', ...
            'VerticalAlignment', 'top')
    end
end



%%% check on meanch vs maxch


% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')


Metadata = fix_nin_sessions(Metadata);
MetadataUnique_OG = unique_metadata(Metadata, 'Participant');



%%% E/F: average vs max peak
Axes = chART.sub_plot([], Grid, [4, nStages+1], [], true, 'F', PlotProps);

hold on

YColor = [.7 .7 .7];
XBins = 0:.2:1.6;
AmplitudeMax = MetadataUnique_OG.R_PeakAmplitude_Iota;
AmplitudeMean = UniqueMatched.R_Amplitude_Iota;
MissingInMatched = isnan(AmplitudeMean);
InBoth = ~MissingInMatched;
BinCenters = XBins(1:end-1) + diff(XBins)/2;
OnlyInMUCounts = histcounts(AmplitudeMax(MissingInMatched), XBins);
InBothCounts = histcounts(AmplitudeMax(InBoth), XBins);
TotalCount = sum([OnlyInMUCounts(:), InBothCounts(:)], 2);

yyaxis left
set(gca, 'ycolor', YColor)
Bars = bar(BinCenters, 100*[OnlyInMUCounts(:), InBothCounts(:)]./TotalCount, 'stacked');
Bars(1).FaceColor = YColor;
Bars(1).EdgeColor = YColor;
Bars(2).FaceColor = 'none';
Bars(2).EdgeColor = 'none';

% Bars = bar(BinCenters, [ OnlyInMUCounts(:), InBothCounts(:)], 'stacked');
% Bars(1).FaceColor = YColor;
% Bars(1).EdgeColor = YColor;
% Bars(2).FaceColor = 'none';
% Bars(2).EdgeColor = 'k';

ylabel('% missing peaks')
chART.set_axis_properties(PlotProps)
xlim([XBins(1) XBins(end)])

yyaxis right
YColor = chART.color_picker(1, '', 'pink');
hold on
plot([XBins(1) XBins(end)], [XBins(1) XBins(end)], 'LineWidth',1, 'Color', YColor)
scatter(AmplitudeMax, AmplitudeMean, 'filled', 'MarkerFaceAlpha',.4, 'MarkerFaceColor',YColor)
axis tight
xlim([XBins(1) XBins(end)])
ylabel('Mean amplitude')
xlabel('Max amplitude')
set(gca, 'ycolor', YColor)

Axes.Units = 'centimeters';
Axes.Position(3) = Axes.Position(3)-0.5;
Axes.Position(1) = Axes.Position(1)-0.2;

chART.sub_plot([], Grid, [4, nStages], [], true, 'E', PlotProps);
hold on
plot(Bands.Iota, Bands.Iota, 'LineWidth',1, 'Color', 'k')

scatter(MetadataUnique_OG.R_PeakFrequency_Iota, UniqueMatched.R_Frequency_Iota, ...
    mat2gray(MetadataUnique_OG.R_PeakAmplitude_Iota, [1 50]), 'filled', 'MarkerFaceAlpha',.4, 'MarkerFaceColor',YColor)
chART.set_axis_properties(PlotProps)
ylabel('Mean channel peak (Hz)')
xlabel('Max channel peak (Hz)')


chART.save_figure('SupplFig_3-1_harmonics.tif', ResultsFolder, PlotProps)

% NOTE TO SELF: most of the high amplitude missing peaks are either at 25
% Hz, so they just flipped to beta, or they're consumed by the equally
% large and broadband beta peak when looking at average. See ercp 1020 and
% ercp1188