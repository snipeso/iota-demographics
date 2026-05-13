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

%%% E) topographies by age group (REM iota, custom bands)
BandIndexes = find(ismember(BandLabels, {'Iota'}));
StageIdx = 5;
nBands = numel(BandIndexes);
nAges = numel(AgeGroupLabels);
MiniGrid = [nAges, nBands];

PlotPropsMini = PlotProps;
PlotPropsMini.Colorbar.Location = 'eastoutside';
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, 'E', PlotPropsMini); axis off;
PlotPropsMini.Axes.xPadding = 10;
PlotPropsMini.Axes.yPadding = 10;
PlotPropsMini.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, '', PlotPropsMini); axis off;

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


%%% F) example spectra: narrowband vs broadband, young vs adult
% PlotProps = Parameters.PlotProps.Manuscript;
% PlotProps.Axes.xPadding = 5;
% PlotProps.Axes.yPadding = 5;

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Space = chART.sub_plot([], Grid, [3 2], [2 2], true, 'F', PlotProps); axis off
MiniGrid = [2 2];

% chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, false);
chART.sub_plot([], Grid, [2, 2], [], true, '', PlotProps);
RowMask = strcmp(Metadata.Dataset, 'ADHD') & strcmp(Metadata.Participant, 'P003') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);
A = gca;
A.Units = 'centimeters';
A.Position(1) = A.Position(1)+.8;
A.Position(4) = A.Position(4) - .3;

ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrowband', .4, .5, PlotProps)

% chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, false);
chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);

RowMask = strcmp(Metadata.Dataset, 'ercp') & strcmp(Metadata.Participant, 'ercp1062') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
A = gca;
A.Units = 'centimeters';
A.Position(1) = A.Position(1)+.8;
chART.plot.vertical_text('Broadband', .4, .5, PlotProps)

% chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, false);
chART.sub_plot([], Grid, [2, 3], [], true, '', PlotProps);
A = gca;
A.Units = 'centimeters';
A.Position(4) = A.Position(4) - .3;
RowMask = strcmp(Metadata.Dataset, 'EPISL') & strcmp(Metadata.Participant, 'P188') & Metadata.Session==1;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), Color, Parameters, PlotProps);

% chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, false);
chART.sub_plot([], Grid, [3, 3], [], true, '', PlotProps);

RowMask = strcmp(Metadata.Dataset, 'Rebound') & strcmp(Metadata.Participant, 'P236') & Metadata.Session==2;
plot_all_REM_power(squeeze(AllPeriodicSpectra(Metadata.RecordingIndex(RowMask),:,:,:)), FrequenciesPeriodic, Chanlocs, Metadata(RowMask,:), DullColor, Parameters, PlotProps);
xlabel('Frequency (Hz)')


%%% G) sigmoid onset/offset times vs age

chART.sub_plot([], Grid, [2, 4], [], true, 'G', PlotProps);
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

chART.sub_plot([], Grid, [3, 4], [], true, '', PlotProps);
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
set(legend, 'location', 'southeast', 'itemtokensize', [10 10])
title('Out of REM')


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
set(legend, 'ItemTokenSize', [10 10], 'location', 'southeast')

chART.save_figure('SupplFig5-1_PeakPrevalenceAllBandsStages.tif', SupplResultsFolder, PlotProps)



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 5-2 to 4: peak properties by age, all bands and stages

% CLAUDETODO: there are currently up to 3 groups being plotted and r^2
% calcualted in some of these figures, but they should be the same two
% groups as the main figure. fix.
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
