% Figure 1: distribution of all detected periodic peaks across stages and age
% (main figure: harmonics excluded; suppl: harmonics included).
% Suppl includes harmonic correlation plots, proportion of iota by age/stage,
% and cross-stage frequency correlations.
% Inputs: AverageStagePeaks.mat, AllStagePeaksByBand.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'AverageStagePeaks.mat'), 'ScoringLabels', 'ScoringIndexes', ...
    'AllPeriodicPeaksWithHarmonics', 'MatchHarmonics', 'AllPeriodicPeaksTable') 

[MatchHarmonics, UniqueMatched] = adjust_metadata(MatchHarmonics, true);

nStages = numel(ScoringIndexes);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 1: all peaks by stage (harmonics excluded)

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 1;
PlotProps.Scatter.Alpha = .3;
Grid = [1, nStages+1];
XLim = [2 45];
CLims = [6 60];
YLims = [0 25];
SLims = [min(AllPeriodicPeaksWithHarmonics.Amplitude), max(AllPeriodicPeaksWithHarmonics.Amplitude)];

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width 7])
for ScoringIdx = 1:nStages
    PP = sortrows(AllPeriodicPeaksTable(AllPeriodicPeaksTable.Stage == ScoringIndexes(ScoringIdx), :), 'Age', 'descend'); % sort so rarer adults render on top

    chART.sub_plot([], Grid, [1, nStages-ScoringIdx+1], [], 1, '', PlotProps);
    hold on

    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);
    plot_peak_boxes(Bands, PlotProps, ScoringIdx == nStages)
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)

 if ScoringIdx <nStages
   ylabel('')
   xlabel('')
 end
end

PlotProps.Colorbar.Location = 'west';
chART.sub_plot([], Grid, [1, nStages+1], [], true, '', PlotProps);
axis off
Ax = chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);
 Ax.Units= 'centimeters';
 Ax.Position(1) = Ax.Position(1)-1;
chART.set_axis_properties(PlotProps)
chART.save_figure('Figure1_AllStagesPeaks.tif', MainResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 1-1

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [1 1];

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width/3 7])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);

DemoEdges = 7:1:71;
DemoCenters = DemoEdges(1:end-1) + diff(DemoEdges)/2;
DemoMasks = { ...
    strcmp(UniqueMatched.Lab, 'KISPI') & strcmp(UniqueMatched.Group, 'HC'); ...
    strcmp(UniqueMatched.Lab, 'NIN')   & strcmp(UniqueMatched.Group, 'HC'); ...
    strcmp(UniqueMatched.Lab, 'KISPI') & strcmp(UniqueMatched.Group, 'ADHD'); ...
    strcmp(UniqueMatched.Lab, 'NIN')   & strcmp(UniqueMatched.Group, 'insomnia')};
DemoLabels = {'Zurich healthy', 'Amsterdam healthy', 'ADHD', 'insomnia'};
DemoColors = [0.4 .4 .4; .2 .2 .2; chART.color_picker(1, '', 'red'); chART.color_picker(1, '', 'yellow')];

DemoCounts = zeros(numel(DemoCenters), numel(DemoMasks));
for GroupIdx = 1:numel(DemoMasks)
    DemoCounts(:, GroupIdx) = histcounts(UniqueMatched.Age(DemoMasks{GroupIdx}), DemoEdges);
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
%% Suppl Figure 1-2

clc
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Scatter.Alpha = .1;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 20;
Grid = [4, nStages+1];
XLim = [2 45];
CLims = [6 60];
YLims = [0 25];
SLims = [min(AllPeriodicPeaksWithHarmonics.Amplitude), max(AllPeriodicPeaksWithHarmonics.Amplitude)];

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width 24])

%%% A) all peaks including harmonics
for ScoringIdx = 1:nStages
    PP = sortrows(AllPeriodicPeaksWithHarmonics(AllPeriodicPeaksWithHarmonics.Stage == ScoringIndexes(ScoringIdx), :), 'Age', 'descend');
    PlotProps.Scatter.Alpha = .3;

    Letter = ''; if ScoringIdx == nStages; Letter = 'A'; end
    chART.sub_plot([], Grid, [1, nStages - ScoringIdx+1], [], 1, Letter, PlotProps);
    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);
    plot_peak_boxes(Bands, PlotProps, ScoringIdx == nStages)
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx > 1; ylabel(''); end
end

PlotProps.Colorbar.Location = 'west';
chART.sub_plot([], Grid, [1, nStages+1], [], true, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);
chART.set_axis_properties(PlotProps)


%%% B) harmonic correlations (lower-frequency peak vs iota peak)
for ScoringIdx = 1:nStages
    Letter = ''; if ScoringIdx == nStages; Letter = 'B'; end

    chART.sub_plot([], Grid, [2, nStages - ScoringIdx+1], [], 1, Letter, PlotProps);
    plot_harmonics(MatchHarmonics, ScoringLabels{ScoringIdx}, ScoringLabels{ScoringIdx},  CLims, PlotProps)
    title(ScoringLabels{ScoringIdx})

    if ScoringIdx == nStages; ylabel('Iota peak (Hz)'); end
end


%%% C) N2 vs iota corr
chART.sub_plot([], Grid, [2, nStages+1], [], true, 'C', PlotProps);
plot_harmonics(MatchHarmonics, 'N2', 'R',  CLims, PlotProps)
ylabel('R iota peak (Hz)')

%%% C) proportion of iota by amplitude class and age bin
IotaThresholds = [-inf, -1, 0.1, 0.3, inf];
IotaBinLabels = {'no peak', '< 0.1 pp', '0.1-0.3 pp', '>0.3 pp'};
HarmonicRange = 2;
HarmonicLabels = {'Harmonic'};
HarmonicColors = [.55 .55 .55];
IotaClassLabels = [HarmonicLabels, IotaBinLabels];
AgeBins = [0 12 20 30 55 70.1];
LegendColors = [];

for ScoringIdx = 1:nStages
    Letter = ''; if ScoringIdx == nStages; Letter = 'D'; end

    MU = UniqueMatched;
    AmplitudeColumn = [ScoringLabels{ScoringIdx}, '_Amplitude_Iota'];
    MU.(AmplitudeColumn)(isnan(MU.(AmplitudeColumn))) = -2;
    MU.IotaClass = categorical(1 + discretize(MU.(AmplitudeColumn), IotaThresholds));

    Frequencies1 = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Iota']);
    FrequenciesLower = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Lower']);
    Amplitudes1 = MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Iota']);
    AmplitudesLower = MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Lower']);

    isHarmonic = ...
        (abs(FrequenciesLower*2 - Frequencies1) <= HarmonicRange | ...
        abs(FrequenciesLower*3 - Frequencies1) <= HarmonicRange) & ...
        AmplitudesLower >= Amplitudes1;
    MU.IotaClass(isHarmonic) = categorical(1);

    BarColors = [HarmonicColors; flip(select_band_colors({'Iota'}, numel(IotaBinLabels)  ))];
    BarColors(2, :) = [.95 .95 .95];
    if isempty(LegendColors); LegendColors = BarColors; end

    chART.sub_plot([], Grid, [3, nStages - ScoringIdx+1], [], true, Letter, PlotProps);
    stacked_bars_by_age(MU, 'IotaClass', IotaClassLabels, BarColors, PlotProps, AgeBins)
    legend off
    title(ScoringLabels{ScoringIdx})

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
set(legend, 'itemtokensize', [10 10], 'location', 'northwest', 'FontSize', PlotProps.Text.LegendSize)


%%% E) cross-stage iota frequency correlations (vs REM)
TrendColor = [0 0 0];
for ScoringIdx = 1:nStages-1
    Letter = ''; if ScoringIdx == nStages-1; Letter = 'E'; end

    MU = UniqueMatched;
    C = MU.Age;
    X = MU.R_Frequency_Iota;
    Y = MU.([ScoringLabels{ScoringIdx}, '_Frequency_Iota']);
    S = mat2gray(MU.([ScoringLabels{ScoringIdx}, '_Amplitude_Iota']), [1 30]);

    chART.sub_plot([], Grid, [4, nStages - ScoringIdx], [], true, Letter, PlotProps);
    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', TrendColor, 'LineWidth', 1)
    scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4)
    chART.set_axis_properties(PlotProps)
    xlim(Bands.Iota)
    ylim(Bands.Iota)
    xlabel('R iota frequency (Hz)')
    ylabel([ScoringLabels{ScoringIdx}, ' iota frequency (Hz)'])
    title(ScoringLabels{ScoringIdx})
    clim(CLims)
end


%%% E/F) max-channel vs mean-channel peak comparison
load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')
Metadata = fix_nin_sessions(Metadata);
MetadataUnique_OG = unique_metadata(Metadata, 'Participant', false, 'TimeREM');

CommonParticipants = intersect(UniqueMatched.Participant, MetadataUnique_OG.Participant);
UniqueMatched    = sortrows(UniqueMatched(ismember(UniqueMatched.Participant, CommonParticipants), :), 'Participant');
MetadataUnique_OG = sortrows(MetadataUnique_OG(ismember(MetadataUnique_OG.Participant, CommonParticipants), :), 'Participant');

YColor = chART.color_picker(1, '', 'pink');
XBins = 0:.2:1.6;
BinCenters = XBins(1:end-1) + diff(XBins)/2;
AmplitudeMax = MetadataUnique_OG.R_PeakAmplitude_Iota; %TODOFIX
AmplitudeMean = UniqueMatched.R_Amplitude_Iota;
MissingInMatched = isnan(AmplitudeMean);
InBoth = ~MissingInMatched;
OnlyInMUCounts = histcounts(AmplitudeMax(MissingInMatched), XBins);
InBothCounts = histcounts(AmplitudeMax(InBoth), XBins);
TotalCount = sum([OnlyInMUCounts(:), InBothCounts(:)], 2);


chART.sub_plot([], Grid, [4, nStages], [], true, 'F', PlotProps);
hold on
plot(Bands.Iota, Bands.Iota, 'LineWidth', 1, 'Color', 'k')
scatter(MetadataUnique_OG.R_PeakFrequency_Iota, UniqueMatched.R_Frequency_Iota, ...
    mat2gray(MetadataUnique_OG.R_PeakAmplitude_Iota, [1 50]), 'filled', 'MarkerFaceAlpha', .4, 'MarkerFaceColor', YColor)
chART.set_axis_properties(PlotProps)
ylabel('Mean channel peak (Hz)')
xlabel('Max channel peak (Hz)')
corner_corr(MetadataUnique_OG.R_PeakFrequency_Iota,  UniqueMatched.R_Frequency_Iota, PlotProps)


% NOTE: most high-amplitude missing peaks are at 25 Hz (flipping into beta)
% or are consumed by an equally large broadband beta peak in the average.
% See ercp1020 and ercp1188 for examples.

Axes = chART.sub_plot([], Grid, [4, nStages+1], [], true, 'G', PlotProps);
hold on
yyaxis left
set(gca, 'ycolor', [.7 .7 .7])
Bars = bar(BinCenters, 100*[OnlyInMUCounts(:), InBothCounts(:)]./TotalCount, 'stacked');
Bars(1).FaceColor = [.7 .7 .7]; Bars(1).EdgeColor = [.7 .7 .7];
Bars(2).FaceColor = 'none'; Bars(2).EdgeColor = 'none';
ylabel('% missing peaks')
chART.set_axis_properties(PlotProps)
xlim([XBins(1) XBins(end)])

yyaxis right
hold on
plot([XBins(1) XBins(end)], [XBins(1) XBins(end)], 'LineWidth', 1, 'Color', YColor)
scatter(AmplitudeMax, AmplitudeMean, 'filled', 'MarkerFaceAlpha', .4, 'MarkerFaceColor', YColor)
axis tight
xlim([XBins(1) XBins(end)])
ylabel('Mean amplitude')
xlabel('Max amplitude')
set(gca, 'ycolor', YColor)
Axes.Units = 'centimeters';
Axes.Position(3) = Axes.Position(3) - 0.5;
Axes.Position(1) = Axes.Position(1) - 0.2;
corner_corr(AmplitudeMax, AmplitudeMean, PlotProps)

chART.save_figure('SupplFig_1-2_harmonics.svg', SupplResultsFolder, PlotProps)

%% spontaneous edges of iota band in wakefulness and REM sleep
toPlot = true;

PlotProps = Parameters.PlotProps.Manuscript;

% REM
figure('Units','centimeters','Position',[0 0 25, 8]) % figure just for quality check
subplot(1, 3, 1)
Data =  AllPeriodicPeaksTable.Frequency(AllPeriodicPeaksTable.Stage==1);
[MaxFrequency, Edges] =  find_eeg_band(Data, 30, toPlot);
title(['REM iota: ', num2str(MaxFrequency), ' Hz [', num2str(Edges(1)), '-', num2str(Edges(2)), ' Hz]']) 


% wake iota
subplot(1, 3, 2)
Data =  AllPeriodicPeaksTable.Frequency(AllPeriodicPeaksTable.Stage==0);
[MaxFrequency, Edges] =  find_eeg_band(Data, 30, toPlot);
title(['Wake iota: ', num2str(MaxFrequency), ' Hz [', num2str(Edges(1)), '-', num2str(Edges(2)), ' Hz]']) 


% wake alpha for reference
subplot(1, 3, 3)
Data =  AllPeriodicPeaksTable.Frequency(AllPeriodicPeaksTable.Stage==0);
[MaxFrequency, Edges] =  find_eeg_band(Data, 10, toPlot);
title(['Wake alpha: ', num2str(MaxFrequency), ' Hz [', num2str(Edges(1)), '-', num2str(Edges(2)), ' Hz]']) 

chART.save_figure('SupplStat_BandEdges.svg', SupplResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Functions

function plot_peak_boxes(Bands, PlotProps, ShowLabels)
% Mark narrow/broad iota and beta regions on the frequency-bandwidth axes.
BoxColor = [.5 .5 .5];
yyaxis left
hold on
rectangle('Position', [Bands.Iota(1) 1, diff(Bands.Iota), 4], ...
    'Curvature', .3, 'EdgeColor', BoxColor)
rectangle('Position', [Bands.Iota(1) 6, diff(Bands.Iota), 10], ...
    'Curvature', .3, 'EdgeColor', BoxColor, 'LineStyle', ':')
rectangle('Position', [Bands.Beta(1) 4, diff(Bands.Beta), 20], ...
    'Curvature', .3, 'EdgeColor', BoxColor, 'LineStyle', '--')

if ~ShowLabels; return; end
% Anchor each label's top-left corner to its rectangle's top-right corner.
text(Bands.Iota(2)+.5, 1+4, {'iota'; 'narrow'}, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize)
text(Bands.Iota(2)+.5, 6+10, {'iota'; 'broad'}, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize)
text(Bands.Beta(2)+.5, 4+20, 'beta', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize)
end

function plot_harmonics(MatchHarmonics, StageX, StageY, CLims, PlotProps)

TrendColor = [0 0 0];


X = MatchHarmonics.([StageX, '_Frequency_Lower']);
Y = MatchHarmonics.([StageY, '_Frequency_Iota']);
S = chART.mat2gray(MatchHarmonics.([StageX, '_Amplitude_Lower']), [1 30]);
C = MatchHarmonics.Age;
hold on
plot([8 13], [8 13]*3, 'Color', TrendColor, 'LineWidth', 1)
plot([12 20], [12 20]*2, 'Color', TrendColor, 'LineWidth', 1)
scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4)
xlim([8 20])
ylim([25 40])
xlabel(['Main ', StageX ' peak (Hz)'])
clim(CLims)
chART.set_axis_properties(PlotProps)

end


function corner_corr(X, Y, PlotProps)
Valid = ~isnan(X) & ~isnan(Y);
if numel(X(Valid)) > 2 && numel(unique(X(Valid))) > 1 && numel(unique(Y(Valid))) > 1
    [R, p] = corr(X(Valid), Y(Valid), 'Rows', 'complete');
    RString = replace(num2str(R, '%.2f'), '0.', '.');
    if p < .001
        pString = ' p<.001';
    else
        pString = [ ' p=', replace(num2str(p, '%.3f'), '0.', '.')];
    end
    XLims = xlim; YLimsCurrent = ylim;
    text(XLims(1), YLimsCurrent(2), {[' R=', RString]; pString}, ...
        'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top')
end
end


function [x, y] = smooth_distribution(data, toPlot)


data = data(:);                 % your samples as a column vector
data = data(~isnan(data));             % remove NaNs
[y, x] = ksdensity(data);       % nonparametric smooth density estimate

if toPlot
histogram(data, 'Normalization', 'pdf')
hold on
plot(x, y, 'LineWidth', 2)
hold off
xlabel('Value')
ylabel('Density')
end
end

function [MaxFrequency, Edges] = find_distribution_edges(Distribution, Frequencies, StartingFrequency, DefaultPercentOfPeak)
arguments
    Distribution
    Frequencies
    StartingFrequency
    DefaultPercentOfPeak = .05;
end

%%% find clost peak to target
[pks, locs] = findpeaks(Distribution, Frequencies);

MaxIdx = dsearchn(locs(:), StartingFrequency);
MaxFrequency = locs(MaxIdx);
MaxAmplitude = pks(MaxIdx);
MaxIdx = dsearchn(Frequencies(:), MaxFrequency); % location in the whole frequency array

%%% find local minima around that peak

% before
[pks, locs] = findpeaks(-Distribution(1:MaxIdx-1), Frequencies(1:MaxIdx-1)); % find local minima

if isempty(locs) % use X% of the peak amplitude if there is no peak
    warning('There are no local minima before the peak')
    MinIdx = find(Distribution(1:MaxIdx-1) < MaxAmplitude*DefaultPercentOfPeak, 1, 'last');
    if isempty(MinIdx)
        warning('There is no minimum below threshold')
        MinStart = Frequencies(1);
    else
        MinStart = Frequencies(MinIdx);
    end
else
    MinStart = locs(end);
end

% after
AfterFreqs = Frequencies(MaxIdx+1:end);
AfterDistribution = Distribution(MaxIdx+1:end);
[pks, locs] = findpeaks(-AfterDistribution, AfterFreqs); % find local minima

if isempty(locs) % use X% of the peak amplitude if there is no peak
    warning('There are no local minima after the peak')
    MinIdx = find(AfterDistribution < MaxAmplitude*DefaultPercentOfPeak, 1, 'first');
    if isempty(MinIdx)
        warning('There is no minimum below threshold')
        MinEnd = AfterFreqs(end);
    else
        MinEnd = AfterFreqs(MinIdx);
    end
else
    MinEnd = locs(1);
end

Edges = [MinStart, MinEnd];

MaxFrequency = round(MaxFrequency);
Edges = round(Edges);
end

function [MaxFrequency, Edges] = find_normal_edges(data, toPlot)

pd = fitdist(data, 'Normal');

MaxFrequency = pd.mu;
Sigma = pd.sigma;
lower2sigma = MaxFrequency - 2*Sigma;
upper2sigma = MaxFrequency + 2*Sigma;

Edges = round([lower2sigma, upper2sigma]);
MaxFrequency = round(MaxFrequency);

if toPlot
    [f, xi] = ksdensity(data);
    yy = normpdf(xi, MaxFrequency, Sigma);
hold on
plot(xi, yy, ':', 'LineWidth', 2)
end
xlim([0 50])
end

function [MaxFrequency, Edges] = find_eeg_band(Data, TargetFrequency, toPlot)

 [Freqs, Distribution] = smooth_distribution(Data, toPlot);
 [MaxFrequency, Edges] = find_distribution_edges(Distribution, Freqs, TargetFrequency, .05);

 DataIota = Data(Data>Edges(1) & Data<Edges(2));
 [MaxFrequency, Edges] = find_normal_edges(DataIota, toPlot);

end
