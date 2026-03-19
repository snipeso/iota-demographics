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

PlotProps = Parameters.PlotProps.Manuscript;

%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'CyclePower'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')


%% what correlates with iota, basic check


Iota = 'CustomPower_Iota';
Variables = {'CycleIdx', 'REMDur', 'meanREMDur'};

Grid = [1, numel(Variables)];

figure('Units','centimeters','Position',[0 0 30 10])
for VariableIdx = 1:numel(Variables)
    chART.sub_plot([], Grid, [1, VariableIdx], [], true, '', PlotProps);
    scatter(CycleData.(Variables{VariableIdx}), CycleData.(Iota), mat2gray(CycleData.R_PeakAmplitude_Iota, [.01 40]), CycleData.Age, 'filled', 'MarkerFaceAlpha',.2)
colormap(PlotProps.Color.Maps.Rainbow)
clim([10 60])
xlabel(Variables{VariableIdx})
if VariableIdx ==1
    ylabel('Iota peak amplitude')
end
end
