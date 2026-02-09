clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;


%%% paths
ResultsFolder = fullfile(Paths.Results, 'AllPeaks');
if ~exist(ResultsFolder,'dir')
    mkdir(ResultsFolder)
end


% load in analyses on preprocessed data
CacheName = 'AllStagePeaks.mat';
load(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks',  'ScoringLabels', 'ScoringIndexes')


%% plot scatter of detected peaks

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Scatter.Alpha = .1;
Grid = [1, numel(ScoringIndexes)+1];

XLim = [2 45];
CLims = [6 60];
YLims = [.5 25];
SLims = [.001 max(AllPeriodicPeaks.Amplitude)];

% figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*1.8 PlotProps.Figure.Width/2.5])
close all
for ScoringIdx = 1:numel(ScoringIndexes)

    % sort rows by age so that the rarer adults come out on top
    PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(ScoringIdx) &...
        AllPeriodicPeaks.Session==1, ...
        :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;

    figure('Units','centimeters', 'Position', [0 0 7 7])

      chART.sub_plot([], [1 1], [1, 1], [], 1, '', PlotProps);
    % chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, '', PlotProps);
    Axes = plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, true, PlotProps);
    colorbar off
    % Axes.Units = 'normalized';
    % Axes.Position(1) = Axes.Position(1)-.015; % move it a little bit
    % Axes.Position(3) = Axes.Position(3)+0.0629;
    % title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx>1
        % ylabel('')
    end
    axis square

    chART.save_figure(['PeaksByStage', ScoringLabels{ScoringIdx}], ResultsFolder, PlotProps)
end

%%
  figure('Units','centimeters', 'Position', [0 0 5 5])
% PlotProps.Colorbar.Location = 'east';
% chART.sub_plot([], Grid, [1, numel(ScoringLabels)+1], [], 1, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);

chART.save_figure('Colorbar', ResultsFolder, PlotProps)
% chART.save_figure('PeaksByStage', ResultsFolder, PlotProps)