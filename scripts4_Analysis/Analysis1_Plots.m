clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = KISPIParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Iota = [25 35];

%%% paths
ResultsFolder = fullfile(Paths.Results, 'AllPeaks');
if ~exist(ResultsFolder,'dir')
    mkdir(ResultsFolder)
end


% load in analyses on preprocessed data
CacheName = 'PeriodicParameters_redux.mat';
load(fullfile(CacheDir, CacheName), 'PeriodicPeaks', 'Metadata', 'AllSpectra', 'AllPeriodicSpectra', 'FooofFrequencies', 'Frequencies', 'ScoringIndexes', 'ScoringLabels', 'Bands')

%% plot scatter of detected peaks
ScoringLabels = flip(ScoringLabels);

PlotProps = Parameters.PlotProps.Manuscript;
Grid = [1, numel(ScoringLabels)+1];

XLim = [3 40];
CLims = [3 26];
YLims = [.3 15];


figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*1.8 PlotProps.Figure.Width/2.5])

for ScoringIdx = 1:numel(ScoringLabels)

    % sort rows by age so that the rarer adults come out on top
    PP = sortrows(PeriodicPeaks.(ScoringLabels{ScoringIdx}), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PlotProps.Scatter.Alpha = .5;

    chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, '', PlotProps);
    Axes = plot_periodicpeaks(PP, XLim, YLims, CLims, true, PlotProps);
    colorbar off
    % Axes.Units = 'normalized';
    % Axes.Position(1) = Axes.Position(1)-.015; % move it a little bit
    % Axes.Position(3) = Axes.Position(3)+0.0629;
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx>1
        ylabel('')
    end
end

% PlotProps.Colorbar.Location = 'east';
chART.sub_plot([], Grid, [1, numel(ScoringLabels)+1], [], 1, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps)

chART.save_figure('PeaksByStage', ResultsFolder, PlotProps)

ScoringLabels = flip(ScoringLabels);
