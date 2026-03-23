% load in data from analysis4

% have a Index arrat in metadata, so that it corresponds to the dimentiosn
% of the Topograpies matrices. Then have only unique metadata, (see
% function used elsewhere)


%% in the Metadata table, create a column that assigns categories of age as kids < 20, young (20-40) and old adults (>40)

% make optional whether to plot custom, periodic, or standard topographies,
% and save the filename accordingly.

%% plot a general band x stage grid for the topographies of all the recordings



%% repeat, but splitting into kids < 20, young adults 20-30, and older adults >40



%% plot just custom iota in REM sleep for the three age groups as a smaller figure, selecting only recordings in metadata that have a rem iota peak amplitude > .2


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
PlotProps = Parameters.PlotProps.Manuscript;

PlotType = 'Custom'; % 'Power', 'Periodic', 'Custom'
REMIotaThreshold = .2;

ResultsFolder = check_folder(fullfile(Paths.Results, 'Topographies'));

CacheName = 'Topographies.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'Bands', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'Chanlocs', ...
    'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')

KeepExisting = Metadata.Exists;
Metadata = Metadata(KeepExisting, :);
PowerTopographies = PowerTopographies(KeepExisting, :, :, :);
PeriodicTopographies = PeriodicTopographies(KeepExisting, :, :, :);
CustomTopographies = CustomTopographies(KeepExisting, :, :, :);

[Topographies, TypeLabel] = select_topography_matrix(PlotType, PowerTopographies, PeriodicTopographies, CustomTopographies);
[Metadata, Topographies] = keep_unique_rows(Metadata, Topographies);

Metadata.AgeGroup = repmat({'YoungAdult'}, size(Metadata, 1), 1);
Metadata.AgeGroup(Metadata.Age < 20) = {'Kids'};
Metadata.AgeGroup(Metadata.Age > 40) = {'OlderAdult'};

AgeGroups = {'Kids', 'YoungAdult', 'OlderAdult'};
AgeGroupLabels = {'<20', '20-40', '>40'};

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;


%% all recordings

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+4 PlotProps.Figure.Width])
plot_topography_grid(Topographies, Chanlocs, ScoringLabels, BandLabels, PlotProps)
chART.save_figure([TypeLabel, '_Topographies_All.svg'], ResultsFolder, PlotProps)


%% age groups

for AgeIdx = 1:numel(AgeGroups)
    Keep = strcmp(Metadata.AgeGroup, AgeGroups{AgeIdx});

    if ~any(Keep)
        continue
    end

    figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+4 PlotProps.Figure.Width])
    plot_topography_grid(Topographies(Keep, :, :, :), Chanlocs, ScoringLabels, BandLabels, PlotProps)
    chART.save_figure([TypeLabel, '_Topographies_', AgeGroups{AgeIdx}, '.svg'], ResultsFolder, PlotProps)
end


%% rem iota by age

BandIdxIota = strcmp(BandLabels, 'Iota');
StageIdxREM = strcmp(ScoringLabels, 'R');
KeepStrongIota = Metadata.R_PeakAmplitude_Iota > REMIotaThreshold;

figure('Units','centimeters', 'Position',[0 0 14 5])
Grid = [1 numel(AgeGroups)];

for AgeIdx = 1:numel(AgeGroups)
    Keep = strcmp(Metadata.AgeGroup, AgeGroups{AgeIdx}) & KeepStrongIota;
    chART.sub_plot([], Grid, [1 AgeIdx], [], false, '', PlotProps);

    if any(Keep)
        Data = squeeze(Topographies(Keep, :, StageIdxREM, BandIdxIota));
        Data = mean_rows(Data);
        N = nnz(Keep);
        CLim = quantile(Data, [.01 .99]);
        if CLim(1) == CLim(2)
            CLim = [min(Data), max(Data)];
        end
        chART.plot.eeglab_topoplot(Data, Chanlocs, [], CLim, '', 'Linear', PlotProps)
        chART.plot.topo_corner_text(['N=', num2str(N)])
    else
        axis off
    end

    title(AgeGroupLabels{AgeIdx})
end

chART.save_figure([TypeLabel, '_Topographies_REMIotaByAge.svg'], ResultsFolder, PlotProps)




function plot_topography_grid(Topographies, Chanlocs, ScoringLabels, BandLabels, PlotProps)

Grid = [numel(ScoringLabels), numel(BandLabels)];

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)
        chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Data = squeeze(Topographies(:, :, StageIdx, BandIdx));
        Data = mean_rows(Data);

        if all(isnan(Data))
            axis off
            continue
        end

        N = sum(any(~isnan(squeeze(Topographies(:, :, StageIdx, BandIdx))), 2));
        CLim = quantile(Data, [.01 .99]);
        if CLim(1) == CLim(2)
            CLim = [min(Data), max(Data)];
        end
        chART.plot.eeglab_topoplot(Data, Chanlocs, [], CLim, '', 'Linear', PlotProps)
        chART.plot.topo_corner_text(['N=', num2str(N)])
        colorbar off

        if BandIdx == 1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .15, .5, PlotProps)
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        end
    end
end
end


function Data = mean_rows(Data)

if isvector(Data)
    Data = reshape(Data, 1, []);
end

Data(Data == 0) = nan;
Data = squeeze(mean(Data, 1, 'omitnan'));
end


function [MetadataUnique, TopographiesUnique] = keep_unique_rows(Metadata, Topographies)

[~, Keep] = unique(Metadata.SessionUnique, 'stable');
MetadataUnique = Metadata(Keep, :);
TopographiesUnique = Topographies(Keep, :, :, :);
end


function [Topographies, Label] = select_topography_matrix(PlotType, PowerTopographies, PeriodicTopographies, CustomTopographies)

switch lower(PlotType)
    case 'power'
        Topographies = PowerTopographies;
        Label = 'Power';
    case 'periodic'
        Topographies = PeriodicTopographies;
        Label = 'Periodic';
    case 'custom'
        Topographies = CustomTopographies;
        Label = 'Custom';
    otherwise
        error('PlotType must be Power, Periodic, or Custom')
end
end
