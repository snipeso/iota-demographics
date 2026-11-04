% Figure 1: distribution of all detected periodic peaks across stages and age
% (main figure: harmonics excluded; suppl: harmonics included).
% Suppl includes harmonic correlation plots, proportion of iota by age/stage,
% and cross-stage frequency correlations.
% Suppl Figure 1-3: NREM iota look-alikes.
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

[MatchHarmonics, UniqueMatched] = adjust_metadata(MatchHarmonics);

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

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width 7]);
for ScoringIdx = 1:nStages
    PP = sortrows(AllPeriodicPeaksTable(AllPeriodicPeaksTable.Stage == ScoringIndexes(ScoringIdx), :), 'Age', 'descend'); % sort so rarer adults render on top

    chART.sub_plot([], Grid, [1, nStages-ScoringIdx+1], [], 1, '', PlotProps);
    hold on

    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);
    plot_peak_boxes(Bands, PlotProps, ScoringIdx == nStages)
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize);

    if ScoringIdx <nStages
        ylabel('');
        xlabel('');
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
%% Suppl Figure 1-1: methods

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [1 3];

figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width*.8 7]);

%%% Panel A is constructed in powerpoint, I got lazy.

%%% B) Histogram of all participant ages

AgeEdges = 7:1:71;
AgeCenters = AgeEdges(1:end-1) + diff(AgeEdges)/2;
AgeGroups = { ...
    strcmp(UniqueMatched.Lab, 'KISPI') & strcmp(UniqueMatched.Group, 'HC'); ...
    strcmp(UniqueMatched.Lab, 'NIN')   & strcmp(UniqueMatched.Group, 'HC'); ...
    strcmp(UniqueMatched.Lab, 'KISPI') & strcmp(UniqueMatched.Group, 'ADHD'); ...
    strcmp(UniqueMatched.Lab, 'NIN')   & strcmp(UniqueMatched.Group, 'insomnia')};
Labels = {'Zurich healthy', 'Amsterdam healthy', 'ADHD', 'Insomnia'};
Colors = [0.4 .4 .4; .2 .2 .2;
    chART.color_picker(1, '', 'red'); 
    chART.color_picker(1, '', 'yellow')];

% count members per group per age
AgeCounts = zeros(numel(AgeCenters), numel(AgeGroups));
for GroupIdx = 1:numel(AgeGroups)
    AgeCounts(:, GroupIdx) = histcounts(UniqueMatched.Age(AgeGroups{GroupIdx}), AgeEdges);
end

% plot
chART.sub_plot([], Grid, [1, 1], [], true, 'B', PlotProps);
Bars = bar(AgeCenters, AgeCounts, 'stacked', 'EdgeColor', 'none', 'BarWidth', 1);
for GroupIdx = 1:numel(Bars)
    Bars(GroupIdx).FaceColor = Colors(GroupIdx, :);
end
chART.set_axis_properties(PlotProps)
box off
legend(Labels);
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
xlabel('Age (y)');
ylabel('# participants');


%%% C) histogram of all participants peaks, and how iota bands detected

% REM
chART.sub_plot([], Grid, [1, 2], [], true, 'C', PlotProps);
Data =  AllPeriodicPeaksTable.Frequency(AllPeriodicPeaksTable.Stage==1);
[MaxFrequency, Edges] =  oscip.find_eeg_band(Data, 30, true, select_band_colors({'Iota'}));
chART.set_axis_properties(PlotProps)
text(40, .18, ['Iota: ', num2str(MaxFrequency), ' Hz [', num2str(Edges(1)), '-', num2str(Edges(2)), ' Hz]'], 'horizontalAlignment', 'right', 'FontSize',PlotProps.Text.LegendSize, 'FontName', PlotProps.Text.FontName);
ylim([0 .18])


% wake
chART.sub_plot([], Grid, [1, 3], [], true, '', PlotProps);
Data =  AllPeriodicPeaksTable.Frequency(AllPeriodicPeaksTable.Stage==0);
[MaxFrequency, Edges] =  oscip.find_eeg_band(Data, 30, true, select_band_colors({'Iota'}));
chART.set_axis_properties(PlotProps)
text(40, .28, ['Iota: ', num2str(MaxFrequency), ' Hz [', num2str(Edges(1)), '-', num2str(Edges(2)), ' Hz]'], 'horizontalAlignment', 'right', 'FontSize',PlotProps.Text.LegendSize, 'FontName', PlotProps.Text.FontName);
ylim([0 .28])

chART.save_figure('SupplStat_BandEdges.svg', SupplResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 1-2: harmonics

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

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width 24]);

%%% A) all peaks including harmonics
for ScoringIdx = 1:nStages
    PP = sortrows(AllPeriodicPeaksWithHarmonics(AllPeriodicPeaksWithHarmonics.Stage == ScoringIndexes(ScoringIdx), :), 'Age', 'descend');
    PlotProps.Scatter.Alpha = .3;

    Letter = ''; if ScoringIdx == nStages; Letter = 'A'; end
    chART.sub_plot([], Grid, [1, nStages - ScoringIdx+1], [], 1, Letter, PlotProps);
    plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, false, PlotProps);
    plot_peak_boxes(Bands, PlotProps, ScoringIdx == nStages)
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize);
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
    title(ScoringLabels{ScoringIdx});

    if ScoringIdx == nStages; ylabel('Iota peak (Hz)'); end
end


%%% C) N2 vs iota corr
chART.sub_plot([], Grid, [2, nStages+1], [], true, 'C', PlotProps);
plot_harmonics(MatchHarmonics, 'N2', 'R',  CLims, PlotProps)
ylabel('R iota peak (Hz)');

%%% D) proportion of iota by amplitude class and age bin
IotaThresholds = [-inf, -1, 0.1, 0.3, inf];
IotaBinLabels = {'no peak', '< 0.1 pp', '0.1-<0.3 pp', '>=0.3 pp'};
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
    stacked_bars_by_age(MU, MU.IotaClass, IotaClassLabels, BarColors, PlotProps, AgeBins)
    legend off
    title(ScoringLabels{ScoringIdx});

end

% legend on the side
chART.sub_plot([], Grid, [3, nStages+1], [], false, '', PlotProps);
hold on
LegendHandles = gobjects(numel(IotaClassLabels), 1);
for LabelIdx = 1:numel(IotaClassLabels)
    LegendHandles(LabelIdx) = patch(nan, nan, LegendColors(LabelIdx, :), ...
        'EdgeColor', 'none', 'DisplayName', IotaClassLabels{LabelIdx});
end
chART.set_axis_properties(PlotProps)
axis off
legend(LegendHandles, IotaClassLabels);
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
    plot(Bands.Iota, Bands.Iota, 'Color', TrendColor, 'LineWidth', 1);
    scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4);
    chART.set_axis_properties(PlotProps)
    xlim(Bands.Iota)
    ylim(Bands.Iota)
    xlabel('R iota frequency (Hz)');
    ylabel([ScoringLabels{ScoringIdx}, ' iota frequency (Hz)']);
    title(ScoringLabels{ScoringIdx});
    clim(CLims)
end


%%%%%%%%%%%%%%%%%%
%%% compare max channel to mean channel 


%%% load in data with max channel peak selection, for later comparison

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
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


%%% F) max-channel vs mean-channel peak frequency comparison

chART.sub_plot([], Grid, [4, nStages], [], true, 'F', PlotProps);
hold on
plot(Bands.Iota, Bands.Iota, 'LineWidth', 1, 'Color', 'k');
scatter(MetadataUnique_OG.R_PeakFrequency_Iota, UniqueMatched.R_Frequency_Iota, ...
    mat2gray(MetadataUnique_OG.R_PeakAmplitude_Iota, [1 50]), 'filled', 'MarkerFaceAlpha', .4, 'MarkerFaceColor', YColor);
chART.set_axis_properties(PlotProps)
ylabel('Mean channel peak (Hz)');
xlabel('Max channel peak (Hz)');
corner_corr(MetadataUnique_OG.R_PeakFrequency_Iota,  UniqueMatched.R_Frequency_Iota, PlotProps)


% NOTE: most high-amplitude missing peaks are at 25 Hz (flipping into beta)
% or are consumed by an equally large broadband beta peak in the average.
% See ercp1020 and ercp1188 for examples.


%%% G) Max channel vs mean channel peak amplitude comparison
Axes = chART.sub_plot([], Grid, [4, nStages+1], [], true, 'G', PlotProps);
hold on
yyaxis left
set(gca, 'ycolor', [.7 .7 .7])
Bars = bar(BinCenters, 100*[OnlyInMUCounts(:), InBothCounts(:)]./TotalCount, 'stacked');
Bars(1).FaceColor = [.7 .7 .7]; Bars(1).EdgeColor = [.7 .7 .7];
Bars(2).FaceColor = 'none'; Bars(2).EdgeColor = 'none';
ylabel('% missing peaks');
chART.set_axis_properties(PlotProps)
xlim([XBins(1) XBins(end)])

yyaxis right
hold on
plot([XBins(1) XBins(end)], [XBins(1) XBins(end)], 'LineWidth', 1, 'Color', YColor);
scatter(AmplitudeMax, AmplitudeMean, 'filled', 'MarkerFaceAlpha', .4, 'MarkerFaceColor', YColor);
axis tight
xlim([XBins(1) XBins(end)])
ylabel('Mean amplitude');
xlabel('Max amplitude');
set(gca, 'ycolor', YColor)
Axes.Units = 'centimeters';
Axes.Position(3) = Axes.Position(3) - 0.5;
Axes.Position(1) = Axes.Position(1) - 0.2;
corner_corr(AmplitudeMax, AmplitudeMean, PlotProps)

chART.save_figure('SupplFig_1-2_harmonics.svg', SupplResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 1-3: NREM iota look-alikes

CacheDir = Paths.Cache;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
Channels.coreEEG = [123 27 36 104 70 83]; % preserve the original section's channel selection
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
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 28]);

StageLabelsLocal = {'N3', 'N2', 'N1', 'W', 'R'};

for FileIdx = 1:numel(Filenames)

    StageKeyLabels = {};
    if FileIdx == 1; StageKeyLabels = ScoringLabels; end
    Filepath = extract_filepath(Filenames{FileIdx}, Paths);
    Color = oscip.plot.get_stage_colors(ScoringIndexes(StageIndexes(FileIdx)));

    % spectrogram (needs per-epoch data — loaded from file)
    Space = chART.sub_plot([], Grid, [FileIdx 1], [1 3], true, PlotProps.Indexes.Letters(FileIdx), PlotProps);
    [Spectra1, Frequencies] = plot_timecourse(Filepath, Space, PlotProps, SupplChannels{FileIdx}, Bands.Iota, [], Titles{FileIdx}, YLim, StageKeyLabels);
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
    ylabel('Periodic power (pp)');
    xlabel('Frequency (Hz)');
    if FileIdx > 1
        legend off
    end
    ylim(YLim)
    title('');

    % topography
    Space = chART.sub_plot([], Grid, [FileIdx 5], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Topography, ChanlcsFig, [], [], [], 'Linear', PlotProps);
end

chART.save_figure('SupplFig1-3_NREMiota.tif', SupplResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Functions

function plot_peak_boxes(Bands, PlotProps, ShowLabels)
% Mark narrow/broad iota and beta regions on the frequency-bandwidth axes.
BoxColor = [.5 .5 .5];
yyaxis left
hold on
rectangle('Position', [Bands.Iota(1) 1, diff(Bands.Iota), 4], ...
    'Curvature', .3, 'EdgeColor', BoxColor);
rectangle('Position', [Bands.Iota(1) 6, diff(Bands.Iota), 10], ...
    'Curvature', .3, 'EdgeColor', BoxColor, 'LineStyle', ':');
rectangle('Position', [Bands.Beta(1) 4, diff(Bands.Beta), 20], ...
    'Curvature', .3, 'EdgeColor', BoxColor, 'LineStyle', '--');

if ~ShowLabels; return; end
% Anchor each label's top-left corner to its rectangle's top-right corner.
text(Bands.Iota(2)+.5, 1+4, {'Iota'; 'narrow'}, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize);
text(Bands.Iota(2)+.5, 6+10, {'Iota'; 'broad'}, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize);
text(Bands.Beta(2)+.5, 4+20, 'Beta', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', BoxColor, ...
    'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize);
end

function plot_harmonics(MatchHarmonics, StageX, StageY, CLims, PlotProps)

TrendColor = [0 0 0];


X = MatchHarmonics.([StageX, '_Frequency_Lower']);
Y = MatchHarmonics.([StageY, '_Frequency_Iota']);
S = chART.mat2gray(MatchHarmonics.([StageX, '_Amplitude_Lower']), [1 30]);
C = MatchHarmonics.Age;
hold on
plot([8 13], [8 13]*3, 'Color', TrendColor, 'LineWidth', 1);
plot([12 20], [12 20]*2, 'Color', TrendColor, 'LineWidth', 1);
scatter(X, Y, S, C, 'filled', 'MarkerFaceAlpha', .4);
xlim([8 20])
ylim([25 40])
xlabel(['Main ', StageX ' peak (Hz)']);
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
    text(XLims(1), YLimsCurrent(2), {[' r=', RString]; pString}, ...
        'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
end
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
