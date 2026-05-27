% Figure 5: age effects on iota frequency, amplitude, and bandwidth.
% Topographies by age group. Example spectra (narrowband vs broadband).
% Suppl Fig 1-3: peak properties by age for all bands and stages.
% Suppl Fig 4-8: topographies for all bands and stages by age group.
% Inputs: AllStagePeaksByBand.mat, Topographies.mat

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
IotaThresholds = [-inf .1 .3 .5 inf];
IotaBinLabels = { 'No peak', '< 0.1 pp', '0.1-0.3 pp', '0.3-0.5 pp', '> 0.5 pp'};
SizeColors = [[.8 .8 .8]; flip(chART.color_picker([1, numel(IotaBinLabels)-1], '', 'pink'))];

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringIndexes', 'AllPeriodicSpectra', 'FrequenciesPeriodic', 'Chanlocs', 'Top10ChannelsREMBands', 'AllPeriodicPeaks')

ChanlocsCore = Chanlocs;

[Metadata, MetadataUnique] = adjust_metadata(Metadata, false);

Metadata.Bandwidth = categorical(discretize(Metadata.R_PeakBandwidth_Iota, [0 SplitBandwidthValue, 40]));
MetadataUnique.AgeGroup = discretize(MetadataUnique.Age, [0 20 40 100]);
AgeGroupLabels = {'< 20 y.o.', '20-40 y.o.', ' > 40 y.o.'};


load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels', ...
    'ScoringLabels', 'Chanlocs', 'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')

load(fullfile(CacheDir, 'TransitionSigmoids.mat'), ...
    'SigmoidsIntoREM', 'SigmoidsOutofREM', 'TransitionMetadata')

% cycle-level data for the 3.2.1 LME
load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')
AllCycleData = adjust_metadata(AllCycleData, false);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 5

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 20;
PlotProps.Axes.yPadding = 20;
PlotProps.Figure.Padding = 20;
Grid = [3 4];
MainFigureCLim = [25 30];

% age-frequency colormap: beta-yellow to iota-pink gradient
Beta = chART.utils.dull_colors(chART.color_picker(1, '', 'yellow'), 1.3);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.3);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 20])

%%% A: proportion of peaks by age

AgeBins = Parameters.AgeBins;

AmpClass = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
AmpClass(isnan(AmpClass)) = 0;
MetadataUnique.IotaClass = AmpClass+1;

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
stacked_bars_by_age(MetadataUnique, 'IotaClass', IotaBinLabels, SizeColors, PlotProps, AgeBins)
set(legend, 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize, 'itemtokensize', [10 10])

%%% A) peak properties vs age
SizeThresholds = [-inf 0.3 inf];
chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA1 = gca;
colormap(AxA1, Colormap)
title('Frequency')
ylabel('Frequency (Hz)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 3], [], true, 'C', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA2 = gca;
colormap(AxA2, Colormap)
title('Amplitude')
legend off
ylabel('Periodic power (pp)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 4], [], true, 'D', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA3 = gca;
colormap(AxA3, Colormap)
title('Bandwidth')
legend off
ylabel('Frequency (Hz)')
xlabel('Age (y)')

% NOTE: consider age-matched t-test for frequency differences

%%% E) example spectra: narrowband vs broadband, young vs adult (cols 1-2)
Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Space = chART.sub_plot([], Grid, [2 1], [], true, 'E', PlotProps); axis off

chART.sub_plot([], Grid, [2, 1], [], true, '', PlotProps);
RowMask = strcmp(Metadata.Dataset, 'ADHD') & strcmp(Metadata.Participant, 'P003') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);
A = gca;
A.Units = 'centimeters';
A.Position(4) = A.Position(4) - .3;

ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrowband', .4, .5, PlotProps)

chART.sub_plot([], Grid, [3, 1], [], true, '', PlotProps);
RowMask = strcmp(Metadata.Dataset, 'ercp') & strcmp(Metadata.Participant, 'ercp1062') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
chART.plot.vertical_text('Broadband', .4, .5, PlotProps)

chART.sub_plot([], Grid, [2, 2], [], true, '', PlotProps);
A = gca;
A.Units = 'centimeters';
A.Position(4) = A.Position(4) - .3;
RowMask = strcmp(Metadata.Dataset, 'EPISL') & strcmp(Metadata.Participant, 'P188') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);

chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);
RowMask = strcmp(Metadata.Dataset, 'Rebound') & strcmp(Metadata.Participant, 'P236') & Metadata.Session==2;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
xlabel('Frequency (Hz)')


%%% F) sigmoid onset/offset times vs age (col 3)

chART.sub_plot([], Grid, [2, 3], [], true, 'F', PlotProps);
hold on
plot([3 70], [0 0], ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Beta, [1 40]), 'filled', 'MarkerFaceColor', Beta, 'MarkerFaceAlpha', .4)
scatter(TransitionMetadata.Age, SigmoidsIntoREM(:,  strcmp(BandLabels, 'Iota'), 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Iota, [1 40]), 'filled', 'MarkerFaceColor', Iota, 'MarkerFaceAlpha', .7)
chART.set_axis_properties(PlotProps)
h = lsline; h(1).Color = Iota; h(2).Color = Beta;
h(1).LineWidth = 2; h(2).LineWidth = 2;
xlim([3 70])
ylim([-4 4])
xlabel('Age (y)')
ylabel('Onset (min)')
title('Into REM')

chART.sub_plot([], Grid, [3, 3], [], true, '', PlotProps);
hold on
plot([3 70], [0 0], ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
scatter(TransitionMetadata.Age, SigmoidsOutofREM(:, strcmp(BandLabels, 'Beta'), 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Beta, [1 40]), 'filled', 'MarkerFaceColor', Beta, 'MarkerFaceAlpha', .4)
scatter(TransitionMetadata.Age, SigmoidsOutofREM(:, strcmp(BandLabels, 'Iota'), 3), mat2gray(TransitionMetadata.R_PeakAmplitude_Iota, [1 40]), 'filled', 'MarkerFaceColor', Iota, 'MarkerFaceAlpha', .7)
chART.set_axis_properties(PlotProps)
h = lsline; h(1).Color = Iota; h(2).Color = Beta;
h(1).LineWidth = 2; h(2).LineWidth = 2;
xlim([3 70])
ylim([-4 4])
xlabel('Age (y)')
ylabel('Offset (min)')
legend({'Beta', 'Iota'})
set(legend, 'location', 'southeast', 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
title('Out of REM')


%%% G) topographies by age group (REM iota, custom bands) (col 4)
BandIndexes = find(ismember(BandLabels, {'Iota'}));
StageIdx = 5;
nBands = numel(BandIndexes);
nAges = numel(AgeGroupLabels);
MiniGrid = [nAges, nBands];

PlotPropsMini = PlotProps;
PlotPropsMini.Colorbar.Location = 'eastoutside';
Space = chART.sub_plot([], Grid, [3 4], [2 1], true, 'G', PlotPropsMini); axis off;
PlotPropsMini.Axes.xPadding = 10;
PlotPropsMini.Axes.yPadding = 10;
PlotPropsMini.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3 4], [2 1], true, '', PlotPropsMini); axis off;

for AgeIdx = 1:nAges
    for BandIdx = 1:nBands
        Band = BandIndexes(BandIdx);
        BandLabel = BandLabels{Band};
        KeepRows = MetadataUnique.(['R_PeakAmplitude_', BandLabel])>AmplitudeThreshold & MetadataUnique.AgeGroup == AgeIdx;
        Data = squeeze(CustomTopographies(MetadataUnique.RecordingIndex(KeepRows), :, StageIdx, Band));
        MeanData = squeeze(mean(Data, 1, 'omitnan'));
        N = nnz(~all(isnan(Data), 2));

        chART.sub_figure(MiniGrid, [AgeIdx, BandIdx], [], '', PlotPropsMini, Space, false);
        Axes = gca;
        Axes.Position(1) = Axes.Position(1) - .03;
        chART.plot.eeglab_topoplot(MeanData, Chanlocs, [], [], 'pp', 'Linear', PlotPropsMini)
        colormap(Axes, PlotPropsMini.Color.Maps.Linear)
        chART.plot.topo_corner_text(['N=', num2str(N)], PlotPropsMini)
        xlim([-.55 .65])
        if AgeIdx == 1 && nBands > 1; title(BandLabel); end
        if BandIdx == 1; chART.plot.vertical_text(AgeGroupLabels{AgeIdx}, .2, .5, PlotPropsMini); end

        % get max channels:
        [~, MaxCh] = maxk(MeanData, 5);
        disp(['Max channels for ',AgeGroupLabels{AgeIdx}, ': ', {Chanlocs(MaxCh).labels}])
    end
end

colormap(AxA1, Colormap)
colormap(AxA2, Colormap)
colormap(AxA3, Colormap)


chART.save_figure('Figure5_AgeEffects.tif', MainResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl: peak prevalence by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 15;
PlotProps.Axes.yPadding = 25;
PlotProps.Figure.Padding =40;

BandLabels_local = fieldnames(Bands);
nBands_local = numel(BandLabels_local);
nStages = numel(ScoringLabels);
nIotaBins = numel(IotaThresholds) - 1;
AgeBins_suppl = Parameters.AgeBins;
SupplGrid = [nStages, nBands_local];

BandColorNames = struct('Theta', 'olive', 'Alpha', 'brown', 'Sigma', 'teal', 'Beta', 'orange', 'Iota', 'pink');

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 5.5*nStages])

for StageIdx = 1:nStages
    for BandIdx = 1:nBands_local
        BandName = BandLabels_local{BandIdx};
        StageName = ScoringLabels{StageIdx};
        AmplitudeCol = [StageName, '_PeakAmplitude_', BandName];

        BandColors = flip(chART.color_picker([1, nIotaBins], '', BandColorNames.(BandName)));
        SizeColors = [[.8 .8 .8]; BandColors];

        AmpClass = nan(height(MetadataUnique), 1);
        AmpClass(isnan(MetadataUnique.(AmplitudeCol))) = 1;
        HasPeak = ~isnan(MetadataUnique.(AmplitudeCol));
        AmpClass(HasPeak) = discretize(MetadataUnique.(AmplitudeCol)(HasPeak), IotaThresholds) + 1;
        MetadataUnique.AmpClass = AmpClass;

        chART.sub_plot([], SupplGrid, [StageIdx, BandIdx], [], false, '', PlotProps);
        stacked_bars_by_age(MetadataUnique, 'AmpClass', [{'No peak'}, IotaBinLabels(1:nIotaBins)], SizeColors, PlotProps, AgeBins_suppl)
        legend off

        if StageIdx == 1; title(BandName); end
        if BandIdx == 1; chART.plot.vertical_text(StageName, .35, .5, PlotProps); end
        if StageIdx ~= nStages; xlabel(''); end
        if BandIdx ~= 1; ylabel(''); end
    end
end
legend(IotaBinLabels)
set(legend, 'ItemTokenSize', [10 10], 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize)

chART.save_figure('SupplFig5-1_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 5-2 to 4: peak properties by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
BandLabels_local = fieldnames(Bands);
Measures = {'_PeakAmplitude_', '_PeakBandwidth_', '_PeakFrequency_'};
YLabels = {'Periodic power (pp)', 'Frequency (Hz)', 'Frequency (Hz)'};
Grid = [numel(ScoringLabels), numel(BandLabels_local)];
SupplSizeThresholds = [-inf 0.3 inf]; % match main figure (2 groups)

for MeasureIdx = 1:numel(Measures)
    figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 30])
    for BandIdx = 1:numel(BandLabels_local)
        for StageIdx = 1:numel(ScoringLabels)
            chART.sub_plot([], Grid, [StageIdx, BandIdx], [], true, '', PlotProps);
            plot_scatterplot_band(MetadataUnique, 'Age', ...
                [ScoringLabels{StageIdx}, Measures{MeasureIdx}, BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakFrequency_', BandLabels_local{BandIdx}], ...
                PlotProps, SupplSizeThresholds, Bands.(BandLabels_local{BandIdx}), true)
            xlim([3 70])
            if StageIdx == 1; title(BandLabels_local{BandIdx}); end
            if BandIdx == 1
                chART.plot.vertical_text(ScoringLabels{StageIdx}, .35, .5, PlotProps)
                if StageIdx == numel(ScoringLabels)
                    xlabel('Age (y)')
                    ylabel(YLabels{MeasureIdx})
                end
            end
        end
    end
    colormap(PlotProps.Color.Maps.Rainbow)
    chART.save_figure(['SupplFig_5-', num2str(MeasureIdx+1), '_', Measures{MeasureIdx}, '_AllBandsStages.tif'], SupplResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4-8: topographies by age group, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;
PlotProps.Colorbar.Location = 'north';


for StageIdx = 1:numel(ScoringLabels)
    AverageTopographies = nan(numel(Chanlocs), numel(BandLabels), numel(AgeGroupLabels));
    NTopographies = zeros(numel(BandLabels), numel(AgeGroupLabels));

    for BandIdx = 1:numel(BandLabels)
        for AgeIdx = 1:numel(AgeGroupLabels)

            % KeepRows = MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}])>AmplitudeThreshold & MetadataUnique.AgeGroup == AgeIdx;
            KeepRows = MetadataUnique.AgeGroup == AgeIdx;

            RecordingIndexes = MetadataUnique.RecordingIndex(KeepRows);
            Data = squeeze(PeriodicTopographies(RecordingIndexes, :, StageIdx, BandIdx));
            if isempty(Data) || all(isnan(Data(:))); continue; end

            AverageTopographies(:, BandIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(BandIdx, AgeIdx) = nnz(~all(isnan(Data), 2));
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, BandLabels, AgeGroupLabels, 'row', 'Linear', PlotProps, NTopographies);
    chART.save_figure(['SupplFig_5-', num2str(StageIdx+4), '_Topographies_', ScoringLabels{StageIdx}, '.tif'], SupplResultsFolder, PlotProps)
end


%% Max channel
clc
Young = MetadataUnique.R_PeakChannel_Iota(MetadataUnique.R_PeakAmplitude_Iota>AmplitudeThreshold & MetadataUnique.Age<20);
MaxYoung = mode(Young);
disp(['Max iota channel for < 20: ', ChanlocsCore(MaxYoung).labels])

Mid = MetadataUnique.R_PeakChannel_Iota(MetadataUnique.R_PeakAmplitude_Iota>AmplitudeThreshold & MetadataUnique.Age<40 & MetadataUnique.Age>20);
MaxMid = mode(Mid);
disp(['Max iota channel for 20-40: ', ChanlocsCore(MaxMid).labels])

Old = MetadataUnique.R_PeakChannel_Iota(MetadataUnique.R_PeakAmplitude_Iota>AmplitudeThreshold & MetadataUnique.Age>40);
MaxOld = mode(Old);
disp(['Max iota channel for > 40: ', ChanlocsCore(MaxOld).labels])

figure('Units','centimeters','Position',[0 0 7 7])
hold on
histogram(Young, 0.5:1:90, 'EdgeColor','none') % NB: these are not converted yet
histogram(Mid, 0.5:1:90, 'EdgeColor','none')
histogram(Old, 0.5:1:90, 'EdgeColor','none')

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Quality check: narrowband vs broadband topographies

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'southoutside';
BandwidthGroupLabels = {'Narrowband', 'Broadband'};
BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = 5;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width/2 10])
for GroupIdx = 1:2
    Rows = MetadataUnique.R_PeakAmplitude_Iota > .2 & ...
        MetadataUnique.Bandwidth == (GroupIdx == 2) & strcmp(MetadataUnique.Lab, 'KISPI');
    Data = squeeze(CustomTopographies(MetadataUnique.RecordingIndex, :, StageIdx, BandIdx));
    Data = squeeze(mean(Data(Rows, :), 1, 'omitnan'));
    N = nnz(~isnan(Data));

    chART.sub_plot([], [2 2], [1 GroupIdx], [], false, '', PlotProps)
    chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
    colormap(gca, PlotProps.Color.Maps.Linear)
    chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
    title(BandwidthGroupLabels{GroupIdx})
end
% Note: the frontal edge artifacts are due to net geometry, not a real signal.

chART.save_figure('SupplFig5-10_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% 3.2 Age effects on REM sleep iota (Fig 5)
% Pearson correlations between age and each iota peak property,
% computed separately for participants with a detectable peak (>=
% AmplitudeThreshold) vs those with no/small peaks (paper Fig 5B-D shows
% both, in thick and thin lines). Also a logistic regression for the
% prevalence claim (Fig 5A).

section_header('3.2 Age effects on REM sleep iota (Fig 5)')

%%% Pearson correlations Age x {Frequency, Amplitude, Bandwidth} for iota
AgeMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
AgeMeasureLabels = {'Frequency', 'Amplitude', 'Bandwidth'};

LargeAmpMask = MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

for MeasureIdx = 1:numel(AgeMeasures)
    Col = AgeMeasures{MeasureIdx};
    Vals = MetadataUnique.(Col);

    ValidLarge = isfinite(Vals) & isfinite(MetadataUnique.Age) & LargeAmpMask;
    [rLarge, pLarge] = corr(MetadataUnique.Age(ValidLarge), Vals(ValidLarge));

    ValidSmall = isfinite(Vals) & isfinite(MetadataUnique.Age) & ~LargeAmpMask;
    if nnz(ValidSmall) > 3
        [rSmall, pSmall] = corr(MetadataUnique.Age(ValidSmall), Vals(ValidSmall));
        FragSmall = corr_fragment(rSmall, pSmall, nnz(ValidSmall));
    else
        FragSmall = '(too few small-amp peaks)';
    end

    fprintf('Age x iota %s:\n', AgeMeasureLabels{MeasureIdx});
    fprintf('  Peaks >= %.1f pp: %s\n', AmplitudeThreshold, corr_fragment(rLarge, pLarge, nnz(ValidLarge)));
    fprintf('  Peaks <  %.1f pp: %s\n', AmplitudeThreshold, FragSmall);
end

%%% Prevalence: HasIota ~ Age (logistic regression on unique recordings)
% --- new (anchors the "71% of children -> 30% of older adults" claim)
HasIotaTbl = table(double(~isnan(MetadataUnique.R_PeakAmplitude_Iota) & ...
    MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold), ...
    MetadataUnique.Age, ...
    'VariableNames', {'HasIota', 'Age'});
HasIotaTbl(~isfinite(HasIotaTbl.Age), :) = [];
GLMHas = fitglm(HasIotaTbl, 'HasIota ~ Age', 'Distribution', 'binomial');
bAge   = GLMHas.Coefficients.Estimate(strcmp(GLMHas.Coefficients.Row, 'Age'));
pAge   = GLMHas.Coefficients.pValue(strcmp(GLMHas.Coefficients.Row, 'Age'));
ORperYr = exp(bAge);
fprintf('\nLogistic regression: P(detectable iota peak >= %.1f pp) ~ Age:\n', AmplitudeThreshold);
fprintf('  Odds ratio per year of age = %s, %s, N = %s\n', ...
    t_string(ORperYr, 3), ['p ', p_relation_string(pAge)], n_string(height(HasIotaTbl)));


%%% Bandwidth bimodality by age (Fig 5D claim: kids narrow, adults broad,
% 20-30 split). Reports proportion of narrowband peaks (BW <
% SplitBandwidthValue) per age bin, plus a chi-square test for trend.
% --- new (no Hartigan dip test in this repo; using simpler proportions).
BWMask = ~isnan(MetadataUnique.R_PeakBandwidth_Iota) & ...
    MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;
BWBins = Parameters.AgeBins;
BWBinIdx = discretize(MetadataUnique.Age, BWBins);

fprintf('\nProportion narrowband (BW < %.1f Hz) by age bin, peaks >= %.1f pp:\n', ...
    SplitBandwidthValue, AmplitudeThreshold);
nBins = numel(BWBins) - 1;
NarrowCounts = zeros(nBins, 1); TotalCounts = zeros(nBins, 1);
for BinIdx = 1:nBins
    InBin = BWBinIdx == BinIdx & BWMask;
    TotalCounts(BinIdx) = nnz(InBin);
    NarrowCounts(BinIdx) = nnz(InBin & MetadataUnique.R_PeakBandwidth_Iota < SplitBandwidthValue);
    fprintf('  %.0f-%.0f y.o.: narrow = %s / %s (%s)\n', BWBins(BinIdx), BWBins(BinIdx+1), ...
        n_string(NarrowCounts(BinIdx)), n_string(TotalCounts(BinIdx)), ...
        pct_string(NarrowCounts(BinIdx)/max(TotalCounts(BinIdx),1)));
end
% Chi-square test of independence: bandwidth class (narrow/broad) vs age bin
Observed = [NarrowCounts, TotalCounts - NarrowCounts]; % rows = bins, cols = [narrow broad]
RowSums  = sum(Observed, 2);
ColSums  = sum(Observed, 1);
Expected = RowSums * ColSums / sum(Observed(:));
ChiSq    = sum((Observed(:) - Expected(:)).^2 ./ Expected(:));
DfChi    = (size(Observed,1) - 1) * (size(Observed,2) - 1);
pChi     = 1 - chi2cdf(ChiSq, DfChi);
fprintf('  chi-square (age bin x bandwidth class): chi2 = %s, p %s, df = %s\n', ...
    t_string(ChiSq, 2), p_relation_string(pChi), n_string(DfChi));


%%% Beta vs iota sigmoid onset time difference shrinks with age (Fig 5G)
% --- new (anchors "in children iota followed beta by ~2 minutes, in
% >60 year olds nearly simultaneous"). Pearson corr of (iota - beta) onset
% diff vs age across participants with both onsets detected.
BetaIdxFig5 = strcmp(BandLabels, 'Beta');
IotaIdxFig5 = strcmp(BandLabels, 'Iota');
OnsetDiffInto = SigmoidsIntoREM(:, IotaIdxFig5, 3) - SigmoidsIntoREM(:, BetaIdxFig5, 3);
ValidOD = isfinite(OnsetDiffInto) & isfinite(TransitionMetadata.Age);
[rOD, pOD] = corr(OnsetDiffInto(ValidOD), TransitionMetadata.Age(ValidOD));
fprintf('\nIota-minus-beta sigmoid onset diff (into REM) vs age:\n');
fprintf('  %s\n', corr_fragment(rOD, pOD, nnz(ValidOD)));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% 3.2.1 REM cycle analysis (Fig 5)
% LME of iota custom-band power across REM cycles, separately for the
% Zurich (KISPI) and Amsterdam (NIN) datasets. Paper formula. Filters to
% recordings with iota peak >= AmplitudeThreshold (already done above in
% Figure4 by nan'ing CustomPower_Iota; here we filter rows).
%
% --- moved from Stats1_CycleFactors_MixedEffects.m, simplified to the
% paper formula (no Bandwidth interaction) and split per dataset.
% clc
section_header('3.2.1 REM cycle analysis (Fig 5)')

CycleTblFull = AllCycleData(isfinite(AllCycleData.CustomPower_Iota) & AllCycleData.CycleIdx~=1, :); % & AllCycleData.R_PeakAmplitude_Iota > AmplitudeThreshold
CycleTblFull.Participant     = categorical(CycleTblFull.Participant);
CycleTblFull.RecordingIndex  = categorical(CycleTblFull.RecordingIndex);
CycleFormula = ['CustomPower_Iota ~ Group + Age  +  REMDur +  CycleIdx + PrcntREM +' ...
    '(1|Participant) + (1|Participant:RecordingIndex)'];

% CycleFormula = ['PrcntREM ~ Group + Age  +  CycleIdx + ' ...
%     '(1|Participant) + (1|Participant:RecordingIndex)'];
disp(CycleFormula)

DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = CycleTblFull(ismember(CycleTblFull.Dataset, DataLabs), :);
    if height(Tbl) < 20
        fprintf('%s: too few bouts (N = %d), skipping.\n', DatasetLabels{DatasetIdx}, height(Tbl));
        continue
    end
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age for interpretable main effects

    CycleLME = fitlme(Tbl, CycleFormula);

    fprintf('\n--- %s (N bouts = %d, N participants = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));
    Terms =  CycleLME.CoefficientNames;
    for TermIdx = 1:numel(Terms)
        fprintf('  %s: %s\n', Terms{TermIdx}, lme_term_fragment(CycleLME, Terms{TermIdx}));
    end
end



%% Topographies of model
% Channel-wise LME of REM iota custom-band power on group, controlling for
% age and sex. Fits run once per dataset (KISPI -> ADHD, NIN -> insomnia)
% and are cached in ModelsByDataset so the plotting cell below can be
% rerun without refitting.

BandIdxModel  = 5;
StageIdxModel = 5;
TopoData = squeeze(CustomTopographies(:, :, StageIdxModel, BandIdxModel));

Formula = 'Data ~ Age + Sex + Group + (1|Participant)';

ModelDatasetGroups = {'KISPI', 'NIN'};
ModelDatasetLabels = {'ADHD', 'Insomnia'};
ModelDatasetCoefs  = {'Group_ADHD', 'Group_insomnia'};

ModelsByDataset = cell(numel(ModelDatasetGroups), 1);
for DatasetIdx = 1:numel(ModelDatasetGroups)
    DataLabs = Parameters.Datasets.(ModelDatasetGroups{DatasetIdx});
    Tbl = Metadata(ismember(Metadata.Dataset, DataLabs), :);
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan');
    Tbl.Group(strcmp(Tbl.Group, 'HC')) = {'AA'}; % HC sorts first -> reference level
    Tbl.Participant = removecats(categorical(Tbl.Participant));
    Tbl.Sex   = removecats(categorical(Tbl.Sex));
    Tbl.Group = removecats(categorical(Tbl.Group));

    fprintf('Fitting %s topography (N recordings = %d, N participants = %d)...\n', ...
        ModelDatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));
    ModelsByDataset{DatasetIdx} = model_per_channel(Tbl, TopoData, Formula);
end

% plot
PlotPropsModel = Parameters.PlotProps.Manuscript;
PlotPropsModel.Colorbar.Location = 'southoutside';

figure('Units','centimeters','Position',[0 0 12 8])
for DatasetIdx = 1:numel(ModelDatasetGroups)
    chART.sub_plot([], [1 2], [1, DatasetIdx], [], false, '', PlotPropsModel);
    mixed_model_topography(ModelsByDataset{DatasetIdx}, 'Estimate', ...
        ModelDatasetCoefs{DatasetIdx}, Chanlocs, [], PlotPropsModel, '\beta');
    title(ModelDatasetLabels{DatasetIdx}, 'FontSize', PlotPropsModel.Text.TitleSize)
end

chART.save_figure('Figure5_ModelTopography.tif', MainResultsFolder, PlotPropsModel)




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% 3.2.2 Other demographic effects on REM sleep iota activity (Fig 5)
% LME PeakMeasure ~ Age + Sex + Group + (1|Participant), separately for
% Zurich (HC vs ADHD) and Amsterdam (HC vs insomnia). Three peak
% measures (frequency, amplitude, bandwidth) plus the beta/iota sigmoid
% midpoints into REM.
%
% --- moved from Stats1.m and Stats1_BasicDemographics.m; uses Lab as
% the dataset split (paper says "Amsterdam > 18 and Zurich < 26") so
% SMART is excluded; HC re-coded as 'AA' to make it the reference level.
clc

section_header('3.2.2 Other demographic effects on REM sleep iota activity (Fig 5)')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
% PeakMeasures = {'N2_Power_Beta', 'N2_Power_Iota', 'N2_PeriodicPower_Beta', 'N2_Exponent', 'N2_Offset'};
PeakMeasureLabels = PeakMeasures   ;
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';
DatasetGroupCoef = {'Group_ADHD', 'Group_insomnia'}; % match the non-HC group per dataset

MetadataStat = Metadata;
% null peak properties for recordings without a detectable peak, so they
% don't contribute spurious zeros (Stats1.m logic, same threshold).
for MeasureIdx = 1:numel(PeakMeasures)
    Col = PeakMeasures{MeasureIdx};
    AmpCol = strrep(Col, 'PeakFrequency', 'PeakAmplitude');
    AmpCol = strrep(AmpCol, 'PeakBandwidth', 'PeakAmplitude');
    MetadataStat.(Col)(MetadataStat.R_PeakAmplitude_Iota < AmplitudeThreshold) = nan;
end

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % HC sorts first

% Prevalence outcome: TRUE if an above-threshold REM iota peak was
% detected on this recording. Uses R_PeakFrequency_Iota because the
% null-out loop above set it to NaN whenever R_PeakAmplitude_Iota was
% below threshold (or originally NaN, meaning no peak detected at all).
MetadataStat.HasIota = double(~isnan(MetadataStat.R_PeakFrequency_Iota));

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = MetadataStat(ismember(MetadataStat.Dataset, DataLabs), :);
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan');
    % Make categorical *after* subsetting so unused levels (e.g.,
    % 'insomnia' in the KISPI subset) don't leave empty columns in the
    % design matrix and cause rank deficiency.
    Tbl.Participant = removecats(categorical(Tbl.Participant));
    Tbl.Sex   = removecats(categorical(Tbl.Sex));
    Tbl.Group = removecats(categorical(Tbl.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};

    fprintf('\n--- %s (N recordings = %d, N participants = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(Tbl), numel(unique(Tbl.Participant)));

    % (i) Continuous peak measures
    for MeasureIdx = 1:numel(PeakMeasures)
        formula = [PeakMeasures{MeasureIdx}, DemoFormulaBase];
        try
            DemoLME = fitlme(Tbl, formula);
        catch ME
            fprintf('  %s: model failed (%s)\n', PeakMeasures{MeasureIdx}, ME.message);
            continue
        end
        fprintf('\n  %s (%s):\n', PeakMeasureLabels{MeasureIdx}, formula);
        fprintf('    Age:    %s\n', lme_term_fragment(DemoLME, 'Age'));
        fprintf('    Sex_m:  %s\n', lme_term_fragment(DemoLME, 'Sex_m'));
        fprintf('    %s: %s\n', GroupCoef, lme_term_fragment(DemoLME, GroupCoef));
    end

    % (ii) Prevalence: binomial GLMM on HasIota
    formula = ['HasIota', DemoFormulaBase];
    try
        DemoGLME = fitglme(Tbl, formula, 'Distribution', 'Binomial');
    catch ME
        fprintf('  HasIota: model failed (%s)\n', ME.message);
        continue
    end
    fprintf('\n  iota peak prevalence (%s, binomial GLMM):\n', formula);
    fprintf('    Age:    %s\n', lme_term_fragment(DemoGLME, 'Age'));
    fprintf('    Sex_m:  %s\n', lme_term_fragment(DemoGLME, 'Sex_m'));
    fprintf('    %s: %s\n', GroupCoef, lme_term_fragment(DemoGLME, GroupCoef));
end

%%% Transition midpoints into REM, beta and iota, same demographic LME
fprintf('\n--- Transition midpoints (sigmoid Onset) into REM ---\n');
TM = TransitionMetadata;
TM.Group(strcmp(TM.Group, 'HC')) = {'AA'};
TM.OnsetBeta = SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3);
TM.OnsetIota = SigmoidsIntoREM(:, strcmp(BandLabels, 'Iota'), 3);

OnsetBandLabels = {'Beta', 'Iota'};
OnsetCols       = {'OnsetBeta', 'OnsetIota'};

for DatasetIdx = 1:numel(DatasetGroups)
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    Tbl = TM(ismember(TM.Dataset, DataLabs), :);
    Tbl.Age = Tbl.Age - mean(Tbl.Age, 'omitnan');
    % Re-categorize after subsetting to drop unused levels (same fix as
    % the peak-measures loop above).
    Tbl.Participant = removecats(categorical(Tbl.Participant));
    Tbl.Sex   = removecats(categorical(Tbl.Sex));
    Tbl.Group = removecats(categorical(Tbl.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    fprintf('\n  %s:\n', DatasetLabels{DatasetIdx});
    for BandIdx = 1:numel(OnsetCols)
        formula = [OnsetCols{BandIdx}, DemoFormulaBase];
        try
            OnsetLME = fitlme(Tbl, formula);
        catch ME
            fprintf('    %s: model failed (%s)\n', OnsetBandLabels{BandIdx}, ME.message);
            continue
        end
        fprintf('    %s sigmoid onset (%s):\n', OnsetBandLabels{BandIdx}, formula);
        fprintf('      Age:    %s\n', lme_term_fragment(OnsetLME, 'Age'));
        fprintf('      Sex_m:  %s\n', lme_term_fragment(OnsetLME, 'Sex_m'));
        fprintf('      %s: %s\n', GroupCoef, lme_term_fragment(OnsetLME, GroupCoef));
    end
end
