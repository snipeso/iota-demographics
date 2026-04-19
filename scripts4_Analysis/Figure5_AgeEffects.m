%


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

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')
Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
Metadata.Indexes = transpose([1:size(Metadata, 1)]);
Metadata.Bandwidth = categorical(discretize(Metadata.R_PeakBandwidth_Iota, [0 Parameters.SplitBandwidthValue, 40]));

MetadataUnique = unique_metadata(Metadata, 'Participant');
MetadataUnique.R_PeakAmplitude_Iota(isnan( MetadataUnique.R_PeakAmplitude_Iota)) = 0;
% MetadataUnique(MetadataUnique.R_PeakFrequency_Iota < 26, :) = []; % just quality check, dont use in final figure
% MetadataUnique.IotaClass = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, Parameters.IotaThresholds));
MetadataUnique.Size = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, [-inf Parameters.AmplitudeThreshold inf]));




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

%% Figure 5


MetadataUnique.AgeGroup = discretize(MetadataUnique.Age, [0 20 40 100]);
AgeGroupLabels = {'< 20 y.o.', '20-40 y.o.', ' > 40 y.o.'};


clc
Beta = chART.utils.dull_colors(chART.color_picker(1, '', 'yellow'), 1.3);
Iota = chART.utils.dull_colors(chART.color_picker(1, '', 'pink'), 1.3);
Colormap = chART.utils.custom_gradient(Beta, Iota, 255);



PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 20;
PlotProps.Figure.Padding = 20;
Grid = [3 3];

figure('Units', 'centimeters', 'Position', [0 0 24 20])


%%% A) Correlations with age

ColorCategory = 'Lab';
ColorCategory = 'Size';
Colors = select_band_colors({'Iota'}, [1 4]);
Colors = [Colors(4, :); select_band_colors({'Iota'})];
MainFigureCLim = [25 30];

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, ...
    Parameters.IotaThresholds, MainFigureCLim)
xlim([3 70])
AxA1 = gca;
colormap(AxA1, Colormap)

title('Frequency')
ylabel('Frequency (Hz)')
xlabel('Age (y)')

chART.sub_plot([], Grid, [1 2], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, ...
    Parameters.IotaThresholds, MainFigureCLim)
xlim([3 70])
AxA2 = gca;
colormap(AxA2, Colormap)

title('Amplitude')
legend off
ylabel('Periodic power (pp)')
xlabel('Age (y)')


chART.sub_plot([], Grid, [1 3], [], true, '', PlotProps);
plot_scatterplot_band(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', ...
    'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', PlotProps, ...
    Parameters.IotaThresholds, MainFigureCLim)
xlim([3 70])
AxA3 = gca;
colormap(AxA3, Colormap)

title('Bandwidth')
legend off
ylabel('Frequency (Hz)')
xlabel('Age (y)')


% NOTE TO SELF: do t-test in age-matched group for frequency



%%% B) Topographies
Grid = [3 3];

nAges = numel(AgeGroupLabels);
PlotProps.Colorbar.Location = 'eastoutside';


Space = chART.sub_plot([], Grid, [3 1], [2 1], true, 'B', PlotProps); axis off;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 10;
PlotProps.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3 1], [2 1], true, '', PlotProps); axis off;

CacheName = 'Topographies.mat';
load(fullfile(CacheDir, CacheName),  'BandLabels', ...
    'ScoringLabels', 'Chanlocs', ...
    'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')
Topographies = CustomTopographies;

BandIndexes = find(ismember(BandLabels, {'Iota'}));
StageIdx = 5;
nBands = numel(BandIndexes);
MiniGrid = [nAges, nBands];


for AgeIdx = 1:nAges
    for BandIdx = 1:nBands
        Band = BandIndexes(BandIdx);
        BandLabel = BandLabels{Band};
        Data = squeeze(Topographies(MetadataUnique.Indexes, :, StageIdx, Band));
        Rows = MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_' BandLabel])> Parameters.AmplitudeThreshold ...
            & MetadataUnique.AgeGroup == AgeIdx;
        Data = Data(Rows, :);

        N = nnz(~isnan(Data(:, 1)));

        Data = squeeze(mean(Data, 1, 'omitnan'));
        chART.sub_figure(MiniGrid, [AgeIdx, BandIdx], [], '', PlotProps, Space, false);

        Axes= gca;
        Axes.Position(1) =  Axes.Position(1) - .03;
        chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
        colormap(Axes, PlotProps.Color.Maps.Linear)

        chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
        if AgeIdx ==1 && nBands > 1
            title(BandLabel)
        end

        if BandIdx == 1
            chART.plot.vertical_text(AgeGroupLabels{AgeIdx}, .2, .5, PlotProps)
        end
    end
end

colormap(AxA1, Colormap)
colormap(AxA2, Colormap)
colormap(AxA3, Colormap)




%%% C) example spectra
PlotProps = Parameters.PlotProps.Manuscript;

Space = chART.sub_plot([], Grid, [3 2], [2 2], true, 'C', PlotProps);
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

MiniGrid = [2 2];

Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, Parameters.DullFactor);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ADHD', 'P003_ADHD_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)
ylabel('Periodic power (pp)')
chART.plot.vertical_text('Narrowband', .3, .5, PlotProps)

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'ercp', 'ercp1062_ercp_Session1.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps)
ylabel('Periodic power (pp)')
xlabel('Frequency (Hz)')
chART.plot.vertical_text('Broadband', .3, .5, PlotProps)

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'EPISL', 'P188_EPISL_Session1.mat');
plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, true);
Filepath = fullfile(Paths.Processed, 'Specparam', 'Rebound', 'P236_Rebound_Session2.mat');
plot_all_REM_power(Filepath, Metadata, DullColor, Parameters, PlotProps)
xlabel('Frequency (Hz)')
chART.save_figure('Figure5_AgeEffects.tif', ResultsFolder, PlotProps)


%% Suppl Figure 1-3
close all

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;
% PlotProps.Axes.xPadding = 20;
Measures = {'_PeakAmplitude_', '_PeakBandwidth_', '_PeakFrequency_'};
YLabels = {'Periodic power (pp)', 'Frequency (Hz)', 'Frequency (Hz)'};
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
Stages = Parameters.Labels.ScoringLabels;

Grid = [numel(Stages), numel(BandLabels)];

for MeasureIdx = 1:numel(Measures)
    figure('Units','centimeters','Position',[0 0 30 30])
    for BandIdx = 1:numel(BandLabels)
        for StageIdx = 1:numel(Stages)
            chART.sub_plot([], Grid, [StageIdx, BandIdx], [], true, '', PlotProps);

            plot_scatterplot_band(MetadataUnique, 'Age', ...
                [Stages{StageIdx}, Measures{MeasureIdx}, BandLabels{BandIdx}], ...
                [Stages{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}], ...
                [Stages{StageIdx}, '_PeakFrequency_', BandLabels{BandIdx}], ...
                PlotProps, Parameters.IotaThresholds, Bands.(BandLabels{BandIdx}))
            xlim([3 70])

            if StageIdx == 1
                title(BandLabels{BandIdx})
            end
            if BandIdx == 1
                chART.plot.vertical_text(ScoringLabels{StageIdx}, .35, .5, PlotProps)
                if StageIdx == numel(Stages)
                    xlabel('Age (y)')
                    ylabel(YLabels{MeasureIdx})
                end
            end
        end
    end

    colormap(PlotProps.Color.Maps.Rainbow)

    chART.save_figure(['SupplFig_5-', num2str(MeasureIdx), '_', Measures{MeasureIdx}, '_AllBandsStages.tif'], ResultsFolder, PlotProps)

end




%% Suppl Figure 4-8


% topographies of all bands and all stages
TopographyPlotProps = Parameters.PlotProps.Manuscript;
TopographyPlotProps.Axes.xPadding = 5;
TopographyPlotProps.Axes.yPadding = 5;
TopographyPlotProps.Figure.Padding = 20;
TopographyPlotProps.Colorbar.Location = 'north';
SupplementTopographies = CustomTopographies;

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
            RecordingIndexes = MetadataUnique.Indexes(...
                MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}]) > Parameters.AmplitudeThreshold & ...
                strcmp(MetadataUnique.AgeGroupName, AgeGroupNames{AgeIdx}));

            Data = squeeze(SupplementTopographies(RecordingIndexes, :, StageIdx, BandIdx));
            if isempty(Data) || all(isnan(Data(:)))
                continue
            end

            AverageTopographies(:, BandIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(BandIdx, AgeIdx) = nnz(RecordingIndexes);
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, BandLabels, AgeGroupLabels, 'row', 'Linear', TopographyPlotProps, NTopographies);
    chART.save_figure(['SupplFig_5-', num2str(StageIdx + 3), '_Topographies_', ScoringLabels{StageIdx}, '.tif'], ResultsFolder, TopographyPlotProps)
end


%% quality check:

figure('Units', 'centimeters', 'Position', [0 0 10 20])
BandwidthGroupLabels = {'Narrowband', 'Broadband'};
BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = 5;

for GroupIdx = 1:2
    Rows = MetadataUnique.R_PeakAmplitude_Iota > .2 & ...
        MetadataUnique.Bandwidth == categorical(GroupIdx) & strcmp(MetadataUnique.Lab, 'KISPI');
    Data = squeeze(Topographies(MetadataUnique.Indexes, :, StageIdx, BandIdx));
    Data = Data(Rows, :);

    N = nnz(~isnan(Data(:, 1)));
    Data = squeeze(mean(Data, 1, 'omitnan'));

    subplot(2, 1, GroupIdx)
    chART.plot.eeglab_topoplot(Data, Chanlocs, [], [], 'pp', 'Linear', PlotProps)
    colormap(gca, PlotProps.Color.Maps.Linear)
    chART.plot.topo_corner_text(['N=', num2str(N)], PlotProps)
    title(BandwidthGroupLabels{GroupIdx})
end

% outcome: the funny frontal dots are due to the net



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)

YLim = [-.1 1.2];

REMIdx = 5;

Parts = split(Filepath, '\'); % this is going to break with different OS
File = Parts{end};
Dataset = Parts{end-1};
PartsFilename = split(File, '_');
Participant = PartsFilename{1};
Session = str2double(extractBetween(PartsFilename{3}, 'Session', '.'));

RowIdx = strcmp(Metadata.Dataset, Dataset) & strcmp(Metadata.Participant, Participant) & Session==Metadata.Session;
Channel = Metadata.R_PeakChannel_Iota(RowIdx, :);
Peak = Metadata.R_PeakFrequency_Iota(RowIdx, :);
Amp = Metadata.R_PeakAmplitude_Iota(RowIdx, :);


load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts', 'Frequencies')

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
EpochPowerCore = EpochPower(KeepChannels, :, :);

[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
    EpochPowerCore, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
hold on
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, REMIdx, :)), 'Color',[.7 .7 .7 .2])
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth',3)
plot([Peak Peak], [YLim(1), Amp], 'Color','k')

chART.set_axis_properties(PlotProps)
xticks([10 20 30 40])
box off
ylim(YLim)
axis on
xlim(Parameters.FOOOF.FrequencyRange)
title([num2str(round(Metadata.Age(RowIdx))), ' y.o.'])
end




