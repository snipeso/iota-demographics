clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
CacheDir = Paths.Cache;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

PlotProps = Parameters.PlotProps.Manuscript;

Variables = {'CycleIdx', 'REMDur', 'nREMbouts'};
XLabels = {'Cycle (#)', 'Duration (min)', 'REM bouts (#)'}


%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')

AllCycleData = CycleData;

% CycleData(CycleData.R_PeakFrequency_Iota<26, :) = [];
% CycleData(CycleData.R_PeakAmplitude_Iota < .2, :) = []; % based on corr between sessions
% CycleData(CycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = []; % based on corr between sessions

BW = CycleData.R_PeakBandwidth_Iota > SplitBandwidthValue; % based on distribution
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);

CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.CycleIdx(strcmp(CycleData.Bandwidth, 'Broad')) + 0.1;
CycleData.nREMbouts(strcmp(CycleData.Bandwidth, 'Broad')) = CycleData.nREMbouts(strcmp(CycleData.Bandwidth, 'Broad')) + 0.15;

% match participants
Metadata(Metadata.R_PeakAmplitude_Iota<.2 | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];

% Metadata(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];
MetadataUnique = unique_metadata(Metadata);
[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota>SplitBandwidthValue, false, 3);
CycleDataMatched = CycleData(ismember(CycleData.Participant, [MetadataBB.Participant; MetadataNB.Participant]), :);


%%% load transition data

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Metadata', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')

%% Figure 6: cycle effects split by bandwidth

Grid = [3 3];

PlotProps.Figure.Padding = 30;
%%% A: Whole dataset, split by
Color = select_band_colors({'Iota'});
DullColor = chART.utils.dull_colors(Color, 0.5);
Color = chART.utils.dull_colors(Color, Parameters.BrightFactor);

Colors = [DullColor; Color];
Type = 'CustomPower_Iota';

figure('Units', 'centimeters', 'Position', [0 0 24 20])

for VariableIdx = 1:numel(Variables)
    if VariableIdx == 1
        Letter ='A';
    else
        Letter = '';
    end
    chART.sub_plot([], Grid, [1, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleData, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    legend off
    title(Variables{VariableIdx})
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('All nights', .28, .5, PlotProps)
    end
end
legend({'Broadband', 'Narrowband'})


%%% B: age-matched

for VariableIdx = 1:numel(Variables)
    if VariableIdx == 1
        Letter ='B';
    else
        Letter = '';
    end
    chART.sub_plot([], Grid, [2, VariableIdx], [], true, Letter, PlotProps);
    plot_scattercloud(CycleDataMatched, Variables{VariableIdx}, Type, PlotProps, 'Bandwidth', false, Colors)
    legend off
    if VariableIdx == 1
        ylabel('Periodic power (pp)')
        chART.plot.vertical_text('Age matched', .28, .5, PlotProps)
    end
end


%%% C: transitions
    chART.sub_plot([], Grid, [2, VariableIdx], [], true, Letter, PlotProps);




%% Suppl figure all bands and cycles



PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 15;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;
Type = 'CustomPower_';

Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 20 25])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)

        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
        plot_scatterplot_band(AllCycleData, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], ...
            ['R_PeakAmplitude_', BandLabels{BandIdx}], 'Age', PlotProps, Parameters.IotaThresholds, [10 60])


        axis tight
        colormap(PlotProps.Color.Maps.Rainbow)
        % xlabel(Variables{VariableIdx})
        if VariableIdx ==1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        if BandIdx == 1
            title(Variables{VariableIdx})
        elseif BandIdx ==numel(BandLabels)
            xlabel(XLabels{VariableIdx})
        end
    end
end
chART.save_figure('SupplFig6_AllBandCycleEffects.tif', ResultsFolder, PlotProps)



%% quality check figure (eventually incporate?)


% check bandwidths
figure('Units','centimeters','Position',[0 0 7 6]);hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',[.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10])
