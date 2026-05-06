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

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringIndexes', 'AllPeriodicSpectra', 'FrequenciesPeriodic', 'Chanlocs')

[Metadata, MetadataUnique] = adjust_metadata(Metadata, false);

Metadata.Bandwidth = categorical(discretize(Metadata.R_PeakBandwidth_Iota, [0 SplitBandwidthValue, 40]));
MetadataUnique.AgeGroup = discretize(MetadataUnique.Age, [0 20 40 100]);

load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels', ...
    'ScoringLabels', 'Chanlocs', 'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 5

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 20;
PlotProps.Figure.Padding = 20;
Grid = [3 4];
AgeGroupLabels = {'< 20 y.o.', '20-40 y.o.', ' > 40 y.o.'};
MainFigureCLim = [25 30];

% age-frequency colormap: beta-yellow to iota-pink gradient
Beta = chART.utils.dull_colors(chART.color_picker(1, '', 'yellow'), 1.3);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.3);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 20])

%%% A: proportion of peaks by age

AgeBins = [0 12 20 30 55 70.1];

AmpClass = discretize(MetadataUnique.R_PeakAmplitude_Iota, IotaThresholds);
AmpClass(isnan(AmpClass)) = 0; 
MetadataUnique.IotaClass = AmpClass+1;

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
stacked_bars_by_age(MetadataUnique, 'IotaClass', IotaBinLabels, SizeColors, PlotProps, AgeBins)
set(legend, 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize)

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

%%% B) topographies by age group (REM iota, custom bands)
Topographies = CustomTopographies;
BandIndexes = find(ismember(BandLabels, {'Iota'}));
StageIdx = 5;
nBands = numel(BandIndexes);
nAges = numel(AgeGroupLabels);
MiniGrid = [nAges, nBands];

PlotProps.Colorbar.Location = 'eastoutside';
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, 'E', PlotProps); axis off;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 10;
PlotProps.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, '', PlotProps); axis off;

for AgeIdx = 1:nAges
    for BandIdx = 1:nBands
        Band = BandIndexes(BandIdx);
        BandLabel = BandLabels{Band};
        Data = squeeze(Topographies(MetadataUnique.RecordingIndex, :, StageIdx, Band));
        Rows = MetadataUnique.AgeGroup == AgeIdx;
        Data = Data(Rows, :);
        MeanData = squeeze(mean(Data, 1, 'omitnan'));
        N = nnz(~isnan(Data));

        chART.sub_figure(MiniGrid, [AgeIdx, BandIdx], [], '', PlotProps, Space, false);
        Axes = gca;
        Axes.Position(1) = Axes.Position(1) - .03;
        chART.plot.eeglab_topoplot(MeanData, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
        colormap(Axes, PlotProps.Color.Maps.Linear)
        chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
        if AgeIdx == 1 && nBands > 1; title(BandLabel); end
        if BandIdx == 1; chART.plot.vertical_text(AgeGroupLabels{AgeIdx}, .2, .5, PlotProps); end
    end
end

colormap(AxA1, Colormap)
colormap(AxA2, Colormap)
colormap(AxA3, Colormap)


%%% F) example spectra: narrowband vs broadband, young vs adult
PlotProps = Parameters.PlotProps.Manuscript;
% PlotProps.Axes.xPadding = 5;
% PlotProps.Axes.yPadding = 5;

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Space = chART.sub_plot([], Grid, [3 2], [2 2], true, 'F', PlotProps);
MiniGrid = [2 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, false);
RowMask = strcmp(Metadata.Dataset, 'ADHD') & strcmp(Metadata.Participant, 'P003') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);
ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrowband', .2, .5, PlotProps)

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, false);
RowMask = strcmp(Metadata.Dataset, 'ercp') & strcmp(Metadata.Participant, 'ercp1062') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
chART.plot.vertical_text('Broadband', .2, .5, PlotProps)

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, false);
RowMask = strcmp(Metadata.Dataset, 'EPISL') & strcmp(Metadata.Participant, 'P188') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, false);
RowMask = strcmp(Metadata.Dataset, 'Rebound') & strcmp(Metadata.Participant, 'P236') & Metadata.Session==2;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
xlabel('Frequency (Hz)')


%%% G) transition into and out of REM sleep

chART.sub_plot([], Grid, [2, 4], [], true, 'G', PlotProps);
title('Transitions into REM')
%CLAUDETODO


chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
title('Transitions out of REM')
%CLAUDETODO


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
AgeBins_suppl = [0 12 20 30 55 70.1];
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
set(legend, 'ItemTokenSize', [10 10], 'location', 'southeast')

chART.save_figure('SupplFig5-1_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 5-2 to 4: peak properties by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
BandLabels_local = fieldnames(Bands);
Measures = {'_PeakAmplitude_', '_PeakBandwidth_', '_PeakFrequency_'};
YLabels = {'Periodic power (pp)', 'Frequency (Hz)', 'Frequency (Hz)'};
Grid = [numel(ScoringLabels), numel(BandLabels_local)];

for MeasureIdx = 1:numel(Measures)
    figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width 30])
    for BandIdx = 1:numel(BandLabels_local)
        for StageIdx = 1:numel(ScoringLabels)
            chART.sub_plot([], Grid, [StageIdx, BandIdx], [], true, '', PlotProps);
            plot_scatterplot_band(MetadataUnique, 'Age', ...
                [ScoringLabels{StageIdx}, Measures{MeasureIdx}, BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakFrequency_', BandLabels_local{BandIdx}], ...
                PlotProps, Parameters.IotaThresholds, Bands.(BandLabels_local{BandIdx}), true)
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
AgeGroupNames = {'Kids', 'YoungAdult', 'OlderAdult'};
AgeGroupLabels = {'<20', '20-40', '>40'};

MetadataUnique.AgeGroupName = repmat({'YoungAdult'}, size(MetadataUnique, 1), 1);
MetadataUnique.AgeGroupName(MetadataUnique.Age < 20) = {'Kids'};
MetadataUnique.AgeGroupName(MetadataUnique.Age > 40) = {'OlderAdult'};

for StageIdx = 1:numel(ScoringLabels)
    AverageTopographies = nan(numel(Chanlocs), numel(BandLabels), numel(AgeGroupNames));
    NTopographies = zeros(numel(BandLabels), numel(AgeGroupNames));

    for BandIdx = 1:numel(BandLabels)
        for AgeIdx = 1:numel(AgeGroupNames)
            RecordingIndexes = MetadataUnique.RecordingIndex(strcmp(MetadataUnique.AgeGroupName, AgeGroupNames{AgeIdx}));

            Data = squeeze(CustomTopographies(RecordingIndexes, :, StageIdx, BandIdx));
            if isempty(Data) || all(isnan(Data(:))); continue; end

            AverageTopographies(:, BandIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(BandIdx, AgeIdx) = nnz(~isnan(mean(Data, 2, 'omitnan')));
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, BandLabels, AgeGroupLabels, 'row', 'Linear', PlotProps, NTopographies);
    chART.save_figure(['SupplFig_5-', num2str(StageIdx+4), '_Topographies_', ScoringLabels{StageIdx}, '.tif'], SupplResultsFolder, PlotProps)
end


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
