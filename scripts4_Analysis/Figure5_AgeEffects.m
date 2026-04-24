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
IotaThresholds = Parameters.IotaThresholds;
IotaBinLabels = Parameters.IotaBinLabels;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')
Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
Metadata.Indexes = transpose(1:size(Metadata, 1));
Metadata.Bandwidth = categorical(discretize(Metadata.R_PeakBandwidth_Iota, [0 SplitBandwidthValue, 40]));

MetadataUnique = unique_metadata(Metadata, 'Participant');
MetadataUnique.Size = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, [-inf AmplitudeThreshold inf]));
MetadataUnique.AgeGroup = discretize(MetadataUnique.Age, [0 20 40 100]);

load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels', ...
    'ScoringLabels', 'Chanlocs', 'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 5

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 20;
PlotProps.Figure.Padding = 20;
Grid = [3 3];
AgeGroupLabels = {'< 20 y.o.', '20-40 y.o.', ' > 40 y.o.'};
MainFigureCLim = [25 30];

%%% age-frequency colormap: beta-yellow to iota-pink gradient
Beta = chART.utils.dull_colors(chART.color_picker(1, '', 'yellow'), 1.3);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.3);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);

figure('Units', 'centimeters', 'Position', [0 0 24 20])

%%% A) peak properties vs age
chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, Parameters.IotaThresholds, MainFigureCLim)
xlim([3 70])
AxA1 = gca;
colormap(AxA1, Colormap)
title('Frequency')
ylabel('Frequency (Hz)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 2], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, Parameters.IotaThresholds, MainFigureCLim)
xlim([3 70])
AxA2 = gca;
colormap(AxA2, Colormap)
title('Amplitude')
legend off
ylabel('Periodic power (pp)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 3], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, Parameters.IotaThresholds, MainFigureCLim)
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
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, 'B', PlotProps); axis off;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 10;
PlotProps.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, '', PlotProps); axis off;

for AgeIdx = 1:nAges
    for BandIdx = 1:nBands
        Band = BandIndexes(BandIdx);
        BandLabel = BandLabels{Band};
        Data = squeeze(Topographies(MetadataUnique.Indexes, :, StageIdx, Band));
        Rows = MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabel]) > AmplitudeThreshold ...
            & MetadataUnique.AgeGroup == AgeIdx;
        Data = squeeze(mean(Data(Rows, :), 1, 'omitnan'));
        N = nnz(~isnan(Data));

        chART.sub_figure(MiniGrid, [AgeIdx, BandIdx], [], '', PlotProps, Space, false);
        Axes = gca;
        Axes.Position(1) = Axes.Position(1) - .03;
        chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
        colormap(Axes, PlotProps.Color.Maps.Linear)
        chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
        if AgeIdx == 1 && nBands > 1; title(BandLabel); end
        if BandIdx == 1; chART.plot.vertical_text(AgeGroupLabels{AgeIdx}, .2, .5, PlotProps); end
    end
end

colormap(AxA1, Colormap)
colormap(AxA2, Colormap)
colormap(AxA3, Colormap)


%%% C) example spectra: narrowband vs broadband, young vs adult
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Space = chART.sub_plot([], Grid, [3 2], [2 2], true, 'C', PlotProps);
MiniGrid = [2 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ADHD', 'P003_ADHD_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps);
ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrowband', .3, .5, PlotProps)

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ercp', 'ercp1062_ercp_Session1.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps);
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
chART.plot.vertical_text('Broadband', .3, .5, PlotProps)

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'EPISL', 'P188_EPISL_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps);

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'Rebound', 'P236_Rebound_Session2.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps);
xlabel('Frequency (Hz)')

chART.save_figure('Figure5_AgeEffects.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Peak prevalence by age

PlotProps = Parameters.PlotProps.Manuscript;
AgeBins = [0 12 20 30 55 70.1];
nIotaBins = numel(IotaThresholds) - 1;

SizeLabels = [{'No peak'}, IotaBinLabels(1:nIotaBins)];
SizeColors = [[.5 .5 .5]; Parameters.AmplitudeColors];

AmpClass = nan(height(MetadataUnique), 1);
AmpClass(isnan(MetadataUnique.R_PeakAmplitude_Iota)) = 1;
HasPeak = ~isnan(MetadataUnique.R_PeakAmplitude_Iota);
AmpClass(HasPeak) = discretize(MetadataUnique.R_PeakAmplitude_Iota(HasPeak), IotaThresholds) + 1;
MetadataUnique.IotaClass = AmpClass;

figure('Units', 'centimeters', 'Position', [0 0 8 6])
stacked_bars_by_age(MetadataUnique, 'IotaClass', SizeLabels, SizeColors, PlotProps, AgeBins)
chART.save_figure('Figure5_PeakPrevalenceByAge.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 1-3: peak properties by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
BandLabels_local = fieldnames(Bands);
Measures = {'_PeakAmplitude_', '_PeakBandwidth_', '_PeakFrequency_'};
YLabels = {'Periodic power (pp)', 'Frequency (Hz)', 'Frequency (Hz)'};
Grid = [numel(ScoringLabels), numel(BandLabels_local)];

for MeasureIdx = 1:numel(Measures)
    figure('Units','centimeters','Position',[0 0 30 30])
    for BandIdx = 1:numel(BandLabels_local)
        for StageIdx = 1:numel(ScoringLabels)
            chART.sub_plot([], Grid, [StageIdx, BandIdx], [], true, '', PlotProps);
            plot_scatterplot_band(MetadataUnique, 'Age', ...
                [ScoringLabels{StageIdx}, Measures{MeasureIdx}, BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels_local{BandIdx}], ...
                [ScoringLabels{StageIdx}, '_PeakFrequency_', BandLabels_local{BandIdx}], ...
                PlotProps, Parameters.IotaThresholds, Bands.(BandLabels_local{BandIdx}), 2)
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
    chART.save_figure(['SupplFig_5-', num2str(MeasureIdx), '_', Measures{MeasureIdx}, '_AllBandsStages.tif'], ResultsFolder, PlotProps)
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
            RecordingIndexes = MetadataUnique.Indexes( ...
                MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}]) > AmplitudeThreshold & ...
                strcmp(MetadataUnique.AgeGroupName, AgeGroupNames{AgeIdx}));

            Data = squeeze(CustomTopographies(RecordingIndexes, :, StageIdx, BandIdx));
            if isempty(Data) || all(isnan(Data(:))); continue; end

            AverageTopographies(:, BandIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(BandIdx, AgeIdx) = nnz(RecordingIndexes);
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, BandLabels, AgeGroupLabels, 'row', 'Linear', PlotProps, NTopographies);
    chART.save_figure(['SupplFig_5-', num2str(StageIdx+3), '_Topographies_', ScoringLabels{StageIdx}, '.tif'], ResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Quality check: narrowband vs broadband topographies

PlotProps = Parameters.PlotProps.Manuscript;
BandwidthGroupLabels = {'Narrowband', 'Broadband'};
BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = 5;

figure('Units', 'centimeters', 'Position', [0 0 10 20])
for GroupIdx = 1:2
    Rows = MetadataUnique.R_PeakAmplitude_Iota > .2 & ...
        MetadataUnique.Bandwidth == categorical(GroupIdx) & strcmp(MetadataUnique.Lab, 'KISPI');
    Data = squeeze(CustomTopographies(MetadataUnique.Indexes, :, StageIdx, BandIdx));
    Data = squeeze(mean(Data(Rows, :), 1, 'omitnan'));
    N = nnz(~isnan(Data));

    subplot(2, 1, GroupIdx)
    chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
    colormap(gca, PlotProps.Color.Maps.Linear)
    chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
    title(BandwidthGroupLabels{GroupIdx})
end
% Note: the frontal edge artifacts are due to net geometry, not a real signal.


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl: peak prevalence by age, all bands and stages

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;

BandLabels_local = fieldnames(Bands);
nBands_local = numel(BandLabels_local);
nStages = numel(ScoringLabels);
nIotaBins = numel(IotaThresholds) - 1;
AgeBins_suppl = [0 12 20 30 55 70.1];
SupplGrid = [nStages, nBands_local];

BandColorNames = struct('Theta', 'olive', 'Alpha', 'brown', 'Sigma', 'teal', 'Beta', 'orange', 'Iota', 'pink');

figure('Units', 'centimeters', 'Position', [0 0 6*nBands_local 5*nStages])

for StageIdx = 1:nStages
    for BandIdx = 1:nBands_local
        BandName = BandLabels_local{BandIdx};
        StageName = ScoringLabels{StageIdx};
        AmplitudeCol = [StageName, '_PeakAmplitude_', BandName];

        BandColors = flip(chART.color_picker([1, nIotaBins], '', BandColorNames.(BandName)));
        SizeColors = [[.5 .5 .5]; BandColors];

        AmpClass = nan(height(MetadataUnique), 1);
        AmpClass(isnan(MetadataUnique.(AmplitudeCol))) = 1;
        HasPeak = ~isnan(MetadataUnique.(AmplitudeCol));
        AmpClass(HasPeak) = discretize(MetadataUnique.(AmplitudeCol)(HasPeak), IotaThresholds) + 1;
        MetadataUnique.AmpClass = AmpClass;

        chART.sub_plot([], SupplGrid, [StageIdx, BandIdx], [], true, '', PlotProps);
        stacked_bars_by_age(MetadataUnique, 'AmpClass', [{'No peak'}, IotaBinLabels(1:nIotaBins)], SizeColors, PlotProps, AgeBins_suppl)
        legend off

        if StageIdx == 1; title(BandName); end
        if BandIdx == 1; chART.plot.vertical_text(StageName, .35, .5, PlotProps); end
        if StageIdx ~= nStages; xlabel(''); end
        if BandIdx ~= 1; ylabel(''); end
    end
end

chART.save_figure('SupplFig5_PeakPrevalenceAllBandsStages.tif', ResultsFolder, PlotProps)
