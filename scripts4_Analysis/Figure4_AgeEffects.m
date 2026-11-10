% Figure 4: age effects on iota peak properties.
% supplementary age effects:
% Suppl Figure 4.1: peak prevalence by age for all bands and stages.
% Suppl Figures 4.2–4.4: peak properties by age for all bands and stages.
% Suppl Figures 4.5–4.9: topographies for all bands and stages by age group.
% Suppl Figure 4.10: narrowband vs broadband topographies.
% Inputs: AllStagePeaksByBand.mat, Topographies.mat, Transitions.mat,
% CyclePeriodicActivity.mat

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;

SplitBandwidthValue = Parameters.SplitBandwidthValue;
IotaThresholds = [-inf .1 .3 .5 inf];
IotaBinLabels = { 'No peak', '< 0.1 pp', '0.1-0.3 pp', '0.3-0.5 pp', '> 0.5 pp'};
SizeColors = [[.8 .8 .8]; flip(chART.color_picker([1, numel(IotaBinLabels)-1], '', 'pink'))];

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'AllPeriodicSpectra', ...
    'FrequenciesPeriodic', 'Metadata')
[Metadata, MetadataUnique] = adjust_metadata(Metadata);


load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels', ...
    'ScoringLabels', 'Chanlocs', 'CustomTopographies')

TransitionData = load(fullfile(CacheDir, 'Transitions.mat'), ...
    'SigmoidsIntoREM', 'MetadataUnique');
SigmoidsIntoREM = TransitionData.SigmoidsIntoREM;
TransitionMetadataUnique = TransitionData.MetadataUnique;

CycleData = load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata');
[~, CycleMetadataUnique] = adjust_metadata(CycleData.Metadata);

MetadataUnique.Bandwidth = nan(size(MetadataUnique, 1), 1);
MetadataUnique.Bandwidth(MetadataUnique.R_PeakBandwidth_Iota < SplitBandwidthValue) = 1;
MetadataUnique.Bandwidth(MetadataUnique.R_PeakBandwidth_Iota >= SplitBandwidthValue) = 2;
AgeGroupRange = Parameters.AgeGroupRange;
MetadataUnique.AgeGroup = discretize(MetadataUnique.Age, [-inf AgeGroupRange inf]);
MetadataUnique.AgeGroup(MetadataUnique.Age == AgeGroupRange(2)) = 2;
AgeGroupLabels = {sprintf('< %g y.o.', AgeGroupRange(1)), ...
    sprintf('%g-%g y.o.', AgeGroupRange), sprintf(' > %g y.o.', AgeGroupRange(2))};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 4: overview of iota and age

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 25;
PlotProps.Axes.yPadding = 10;
PlotProps.Figure.Padding = 20;
PlotProps.Scatter.Alpha = .3;
Grid = [4 4];
MainFigureCLim = [20 22];

% age-frequency colormap: beta-yellow to iota-pink gradient
Beta = chART.utils.dull_colors([238 185 116]/255, 1.3);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.2);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 21]);

%%% A: proportion of peaks by age

AgeBins = Parameters.AgeBins;

PeakAmplitudeCategory = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
PeakAmplitudeCategory(isnan(PeakAmplitudeCategory)) = 0;
MetadataUnique.IotaClass = PeakAmplitudeCategory+1;

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
stacked_bars_by_age(MetadataUnique, MetadataUnique.IotaClass, IotaBinLabels, SizeColors, PlotProps, AgeBins)
set(legend, 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize, 'itemtokensize', [5 5], 'position', [  0.1955    0.8005    0.0653    0.0917])
title('Prevalence of REM iota');

%%% B-D) peak properties vs age
SizeThresholds = [-inf 0.3 inf];
chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA1 = gca;
colormap(AxA1, Colormap)
title('Frequency');
ylabel('Frequency (Hz)');
xlabel('Age (y)');

chART.sub_plot([], Grid, [1 3], [], true, 'C', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA2 = gca;
colormap(AxA2, Colormap)
title('Amplitude');
legend off
ylabel('Periodic power (pp)');
xlabel('Age (y)');

chART.sub_plot([], Grid, [1 4], [], true, 'D', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
xlim([3 70])
AxA3 = gca;
colormap(AxA3, Colormap)
title('Bandwidth');
legend off
ylabel('Frequency (Hz)');
xlabel('Age (y)');


%%% E) example spectra: narrowband vs broadband, young vs adult
Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.3);
DullColor = chART.utils.pale_colors(DullColor, 1.5);
Color = chART.utils.dull_colors(Color, 1.1);
NewWidth = 1.5;

chART.sub_plot([], Grid, [4 1], [3 2], true, 'E', PlotProps); axis off
Space = chART.sub_plot([], Grid, [4 1], [3 2], false, '', PlotProps); axis off
Space.Units = 'centimeters';
Space.Position(3) = Space.Position(3) - 1;
miniGrid = [2 2];

% kid
chART.sub_figure(miniGrid, [1 1], [], '', PlotProps, Space, true);
RowMask = strcmp(Metadata.Dataset, 'ADHD') & strcmp(Metadata.Participant, 'P003') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);
A = gca;
A.Units = 'centimeters';
A.Position(4) = A.Position(4) - .3;
A.Position(3) = A.Position(3)+NewWidth;
A.Position(1) = A.Position(1)+.2;

ylabel('Periodic power (pp)');
chART.plot.vertical_text('Narrowband', .45, .5, PlotProps)

% old adult
chART.sub_figure(miniGrid, [2 1], [], '', PlotProps, Space, true);
RowMask = strcmp(Metadata.Dataset, 'ercp') & strcmp(Metadata.Participant, 'ercp1062') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
ylabel('Periodic power (pp)');
xlabel('Frequency (Hz)');
chART.plot.vertical_text('Broadband', .45, .5, PlotProps)
A = gca;
A.Units = 'centimeters';
A.Position(1) = A.Position(1)+.2;
A.Position(3) = A.Position(3)+NewWidth;

% young adult narrow
chART.sub_figure(miniGrid, [1 2], [], '', PlotProps, Space, true);
A = gca;
A.Units = 'centimeters';
A.Position(4) = A.Position(4) - .3;
A.Position(3) = A.Position(3)+NewWidth;

RowMask = strcmp(Metadata.Dataset, 'EPISL') & strcmp(Metadata.Participant, 'P188') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);

% young adult broad
chART.sub_figure(miniGrid, [2 2], [], '', PlotProps, Space, true);
RowMask = strcmp(Metadata.Dataset, 'Rebound') & strcmp(Metadata.Participant, 'P236') & Metadata.Session==2;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
xlabel('Frequency (Hz)');
A = gca;
A.Units = 'centimeters';
A.Position(3) = A.Position(3)+NewWidth;


%%% F: bimpdal histogram

Shift = .8;

chART.sub_plot([], Grid, [2, 3], [], -.8, 'F', PlotProps);

hold on
histogram(MetadataUnique.R_PeakBandwidth_Iota(MetadataUnique.AgeGroup == 1), 1:1:20, 'FaceColor', Color, 'EdgeColor','none',  'FaceAlpha', 1);
histogram(MetadataUnique.R_PeakBandwidth_Iota(MetadataUnique.AgeGroup == 3), 1:1:20, 'FaceColor', DullColor, 'EdgeColor','none', 'FaceAlpha', .6);
histogram(MetadataUnique.R_PeakBandwidth_Iota(MetadataUnique.AgeGroup == 2), 1:1:20, 'FaceColor', 'none', 'EdgeColor','k');

chART.set_axis_properties(PlotProps)
ylabel('N_p');
ylim([0 85])
xlabel('R iota bandwidth (Hz)');
legend([AgeGroupLabels(1), AgeGroupLabels(3), AgeGroupLabels(2)], 'FontName',PlotProps.Text.FontName, 'FontSize',PlotProps.Text.LegendSize);
set(legend, 'itemtokensize', [10 10])
A = gca;
A.Units = 'centimeters';
A.Position(3) = A.Position(3) + 1;
A.Position(1) = A.Position(1)-Shift;


%%% G) sigmoid onset/offset times vs age
XLim = [4 77];
chART.sub_plot([], Grid, [3, 3], [], -.8, 'G', PlotProps);

hold on
ScatIota = scatter(TransitionMetadataUnique.Age, SigmoidsIntoREM(:, strcmp(BandLabels, 'Beta'), 3), ...
    mat2gray(TransitionMetadataUnique.R_PeakAmplitude_Beta, [1 40]), 'filled', 'MarkerFaceColor', Beta, 'MarkerFaceAlpha', PlotProps.Scatter.Alpha-.1, 'HandleVisibility','on');
ScatBeta = scatter(TransitionMetadataUnique.Age, SigmoidsIntoREM(:,  strcmp(BandLabels, 'Iota'), 3), ...
    mat2gray(TransitionMetadataUnique.R_PeakAmplitude_Iota, [1 40]), 'filled', 'MarkerFaceColor', Iota, 'MarkerFaceAlpha', PlotProps.Scatter.Alpha, 'HandleVisibility','on');
chART.set_axis_properties(PlotProps)
ScatIota.Annotation.LegendInformation.IconDisplayStyle = 'off';
ScatBeta.Annotation.LegendInformation.IconDisplayStyle = 'off';

h = lsline; h(1).Color = Iota; h(2).Color = Beta;
h(1).HandleVisibility ='on';h(2).HandleVisibility ='on';
h(1).LineWidth = 2; h(2).LineWidth = 2;
xlim(XLim)
ylim([-4 4])
xlabel('Age (y)');
ylabel('Rise into REM midpoint (min)');
A = gca;
A.Units = 'centimeters';
A.Position(3) = A.Position(3) + 1;
A.Position(1) = A.Position(1)-Shift;
plot(XLim, [0 0], ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off');

legend({'Iota', 'Beta'}, 'FontSize',PlotProps.Text.LegendSize);
set(legend, 'location', 'southeast', 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)


%%% H) Overnight change in iota
chART.sub_plot([], Grid, [4, 3], [], -.8, 'H', PlotProps); axis off
chART.sub_plot([], Grid, [4, 3], [], true, '', PlotProps);

hold on
plot_scatterplot_band(CycleMetadataUnique, 'Age', 'Trend_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, SizeThresholds, MainFigureCLim)
Children = get(gca, 'Children');
Children(1).Position(2) = -.04;
xlim(XLim)
AxA4 = gca;
colormap(AxA4, Colormap)
legend off
ylabel(["Overnight trend"; "(pp/cycle)"]);
xlabel('Age (y)');
plot(XLim, [0 0], ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off');


A = gca;
A.Units = 'centimeters';
A.Position(3) = A.Position(3) + 1;
A.Position(1) = A.Position(1)-Shift;

%%% I) topographies by age group (REM iota, custom bands)
BandIdx = find(ismember(BandLabels, {'Iota'}));
StageIdx = 5;
nAges = numel(AgeGroupLabels);

MiniGrid = [nAges,  1];

PlotPropsMini = PlotProps;
PlotPropsMini.Colorbar.Location = 'eastoutside';
chART.sub_plot([], Grid, [4 4], [3 1], true, 'I', PlotPropsMini); axis off;
Space = chART.sub_plot([], Grid, [4 4], [3 1], false, '', PlotPropsMini); axis off;

PlotPropsMini.Axes.xPadding = 20;
PlotPropsMini.Axes.yPadding = 10;
PlotPropsMini.Figure.Padding = 5;

for AgeIdx = 1:nAges
    KeepRows = MetadataUnique.AgeGroup == AgeIdx; % Note: there's no need to filter out the low amplitude recordings, because they will not have a large impact on averages, unlike when those peaks are used for other things, like z-scored trends

    Data = squeeze(CustomTopographies(MetadataUnique.RecordingIndex(KeepRows), :, StageIdx, BandIdx));
    MeanData = squeeze(mean(Data, 1, 'omitnan'));
    N = nnz(~all(isnan(Data), 2));

    chART.sub_figure(MiniGrid, [AgeIdx, 1], [], '', PlotPropsMini, Space, false);
    Axes = gca;
    Axes.Position(1) = Axes.Position(1) - .03;
    chART.plot.eeglab_topoplot(MeanData, Chanlocs, [], [], 'pp', 'Linear', PlotPropsMini)
    colormap(Axes, PlotPropsMini.Color.Maps.Linear)
    chART.plot.topo_corner_text(['N_p=', num2str(N)], PlotPropsMini)
    xlim([-.55 .65])
    % chART.plot.vertical_text(AgeGroupLabels{AgeIdx}, .1, .5, PlotPropsMini);
    title(AgeGroupLabels{AgeIdx}, 'FontSize',PlotProps.Text.TitleSize);

    % get max channels:
    [~, MaxCh] = maxk(MeanData, 5);
    disp(['Max channels for ',AgeGroupLabels{AgeIdx}, ': ', {Chanlocs(MaxCh).labels}])
end

colormap(AxA1, Colormap)
colormap(AxA2, Colormap)
colormap(AxA3, Colormap)
colormap(AxA4, Colormap)

chART.save_figure('Figure4_AgeEffects.tif', MainResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4.1: peak prevalence by age, all bands and stages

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

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 5.5*nStages]);

for StageIdx = 1:nStages
    StageName = ScoringLabels{StageIdx};
    EnoughData = ~isnan(MetadataUnique.([StageName, '_Power_Theta']));
    for BandIdx = 1:nBands_local
        BandName = BandLabels_local{BandIdx};
        AmplitudeCol = [StageName, '_PeakAmplitude_', BandName];

        BandColors = flip(select_band_colors({BandName}, nIotaBins));
        SizeColors = [[.8 .8 .8]; BandColors];

        PeakAmplitudeCategory = discretize(MetadataUnique.(AmplitudeCol), IotaThresholds) + 1;
        PeakAmplitudeCategory(isnan(MetadataUnique.(AmplitudeCol))) = 1;

        chART.sub_plot([], SupplGrid, [StageIdx, BandIdx], [], false, '', PlotProps);
        stacked_bars_by_age(MetadataUnique(EnoughData, :), PeakAmplitudeCategory(EnoughData), IotaBinLabels, SizeColors, PlotProps, AgeBins_suppl)
        legend off

        if StageIdx == 1; title(BandName); end
        if BandIdx == 1; chART.plot.vertical_text(StageName, .35, .5, PlotProps); end
        if StageIdx ~= nStages; xlabel(''); end
        if BandIdx ~= 1; ylabel(''); end
    end
end
legend(IotaBinLabels);
set(legend, 'ItemTokenSize', [10 10], 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize)

chART.save_figure('SupplFig4-1_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4.2 to 4.4: peak properties by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
BandLabels_local = fieldnames(Bands);
Measures = {'PeakFrequency', 'PeakAmplitude', 'PeakBandwidth'};
YLabels = {'Periodic power (pp)', 'Frequency (Hz)', 'Frequency (Hz)'};
Grid = [numel(ScoringLabels), numel(BandLabels_local)];
SupplSizeThresholds = [-inf 0.3 inf]; % match main figure (2 groups)

for MeasureIdx = 1:numel(Measures)
    figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 30]);
    for BandIdx = 1:numel(BandLabels_local)
        for StageIdx = 1:numel(ScoringLabels)
            chART.sub_plot([], Grid, [StageIdx, BandIdx], [], true, '', PlotProps);
            plot_scatterplot_band(MetadataUnique, 'Age', ...
                [ScoringLabels{StageIdx}, '_', Measures{MeasureIdx}, '_', BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakFrequency_', BandLabels_local{BandIdx}], ...
                PlotProps, SupplSizeThresholds, Bands.(BandLabels_local{BandIdx}))
            xlim([3 70])
            if StageIdx == 1; title(BandLabels_local{BandIdx}); end
            if BandIdx == 1
                chART.plot.vertical_text(ScoringLabels{StageIdx}, .45, .5, PlotProps)
                if StageIdx == numel(ScoringLabels)
                    xlabel('Age (y)');
                    ylabel(YLabels{MeasureIdx});
                end
            end
        end
    end
    colormap(PlotProps.Color.Maps.Rainbow)
    chART.save_figure(['SupplFig4-', num2str(MeasureIdx+1), '_', Measures{MeasureIdx}, '_AllBandsStages.tif'], SupplResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4.5-4.9: topographies by age group, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;
PlotProps.Colorbar.Location = 'north';

TopographyStages = {'R', 'W', 'N1', 'N2', 'N3'};
TopographyStageNames = {'REM', 'Wake', 'N1', 'N2', 'N3'};
[StagesFound, TopographyStageIndexes] = ismember(TopographyStages, ScoringLabels);
assert(all(StagesFound), 'Topographies.mat must contain all five sleep-stage labels.')

for FigureIdx = 1:numel(TopographyStageIndexes)
    StageIdx = TopographyStageIndexes(FigureIdx);
    AverageTopographies = nan(numel(Chanlocs), numel(BandLabels), numel(AgeGroupLabels));
    NTopographies = zeros(numel(BandLabels), numel(AgeGroupLabels));

    for BandIdx = 1:numel(BandLabels)
        for AgeIdx = 1:numel(AgeGroupLabels)
            KeepRows = MetadataUnique.AgeGroup == AgeIdx;

            RecordingIndexes = MetadataUnique.RecordingIndex(KeepRows);
            Data = squeeze(CustomTopographies(RecordingIndexes, :, StageIdx, BandIdx));
            if isempty(Data) || all(isnan(Data(:))); continue; end

            AverageTopographies(:, BandIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(BandIdx, AgeIdx) = nnz(~all(isnan(Data), 2));
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, BandLabels, AgeGroupLabels, 'row', 'Linear', PlotProps, NTopographies);
    Filename = sprintf('SupplFig4-%d_Topographies_%s.tif', FigureIdx + 4, TopographyStageNames{FigureIdx});
    chART.save_figure(Filename, SupplResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4.10: narrowband vs broadband topographies

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'southoutside';
BandwidthGroupLabels = {'Narrowband', 'Broadband'};
BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = 5;
Labs = {'KISPI', 'NIN'};
LabLabels = {'Zurich', 'Amsterdam'};
Grid = [2 2];
figure('Units', 'centimeters', 'Position', [0 0 10 10]);
for GroupIdx = 1:2
    for LabIdx = 1:2
        Rows =  MetadataUnique.Bandwidth == GroupIdx & strcmp(MetadataUnique.Lab, Labs{LabIdx}) & MetadataUnique.AgeGroup == 2;
        Data = squeeze(CustomTopographies(MetadataUnique.RecordingIndex(Rows), :, StageIdx, BandIdx));
        N = nnz(~all(isnan(Data), 2));

        Data = squeeze(mean(Data, 1, 'omitnan'));

        chART.sub_plot([], Grid, [LabIdx GroupIdx], [], false, '', PlotProps);
        chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], '', 'Linear', PlotProps)
        colormap(gca, PlotProps.Color.Maps.Linear)
        chART.plot.topo_corner_text(['N_p=', num2str(N)], PlotProps)
        if GroupIdx==1
            chART.plot.vertical_text(LabLabels{LabIdx}, .1, .5, PlotProps)
        end
        if LabIdx==1
            title(BandwidthGroupLabels{GroupIdx});
        end
    end
end
% Note: the frontal edge artifacts are due to net geometry, not a real signal.

chART.save_figure('SupplFig4-10_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)

