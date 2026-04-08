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

nStages = numel(ScoringIndexes);

AllPeriodicPeaksWithHarmonics.Stage = nan(size(AllPeriodicPeaksWithHarmonics, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    AllPeriodicPeaksWithHarmonics.Stage(AllPeriodicPeaksWithHarmonics.Index==ScoringIdx) = ScoringIndexes(ScoringIdx);
end % TEMP

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Scatter.Alpha = .1;
PlotProps.Axes.xPadding = 5;
Grid = [4, nStages+1];

XLim = [2 45];
CLims = [6 60];
YLims = [0 25];
SLims = [.001 max(AllPeriodicPeaksWithHarmonics.Amplitude)];
SLims = [min(AllPeriodicPeaksWithHarmonics.Amplitude) max(AllPeriodicPeaksWithHarmonics.Amplitude)];


figure('Units','centimeters', 'Position', [0 0 30 25])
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

    if ScoringIdx == 1
        ylabel('Iota peak (Hz)')
    end
end



%%% C: plot distribution of peak amplitudes

Band = 'Iota';
AgeBins = [0 12 20 30 55 70.1];
HarmonicRange = 2;
StageColorNames = {'purple', 'blue', 'green', 'red', 'yellow'};
HarmonicLabels = {'Sigma harmonic', 'Alpha harmonic'};
HarmonicColors = [.45 .45 .45; .7 .7 .7];
IotaClassLabels = [HarmonicLabels, append(Parameters.IotaBinLabels, ' pp')];
% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')

Metadata(isnan(Metadata.N3_Power_Delta)|isinf(Metadata.N3_Power_Delta), :) = []; % TEMP until rerun, then replace with isEmpty
Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
MetadataUnique = unique_metadata(Metadata, 'Participant');
LegendColors = [];

for ScoringIdx = 1:nStages
    if ScoringIdx == 1
        Letter = 'C';
    else
        Letter = '';
    end

    Column = [ScoringLabels{ScoringIdx}, '_PeakAmplitude_Iota'];
    MU = MetadataUnique;
    MU.(Column)(isnan(MU.(Column))) = 0;
    MU.IotaClass = categorical(2 + discretize(MU.(Column), Parameters.IotaThresholds));

    HarmonicSigmaClass = 1;
    HarmonicAlphaClass = 2;

    Frequencies1 = MU.([ScoringLabels{ScoringIdx}, '_PeakFrequency_Iota']);
    Frequencies2 = MU.([ScoringLabels{ScoringIdx}, '_PeakFrequency_Sigma']);
    Frequencies3 = MU.([ScoringLabels{ScoringIdx}, '_PeakFrequency_Alpha']);
    Amplitudes1 = MU.([ScoringLabels{ScoringIdx}, '_PeakAmplitude_Iota']);
    Amplitudes2 = MU.([ScoringLabels{ScoringIdx}, '_PeakAmplitude_Sigma']);
    Amplitudes3 = MU.([ScoringLabels{ScoringIdx}, '_PeakAmplitude_Alpha']);

    isHarmonicSigma = abs(Frequencies2*2 - Frequencies1) <= HarmonicRange & Amplitudes2 >= 2*Amplitudes1;
    isHarmonicAlpha = abs(Frequencies3*3 - Frequencies1) <= HarmonicRange & Amplitudes3 >= 2*Amplitudes1;

    MU.IotaClass(isHarmonicSigma) = categorical(HarmonicSigmaClass);
    MU.IotaClass(isHarmonicAlpha) = categorical(HarmonicAlphaClass);

    IotaColors = flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)], '', StageColorNames{ScoringIdx}));
    BarColors = [HarmonicColors; IotaColors];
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