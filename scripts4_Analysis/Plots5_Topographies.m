clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
PlotProps = Parameters.PlotProps.Manuscript;

PlotType = 'Custom'; % 'Power', 'Periodic', 'Custom'
% PlotType = 'Periodic'; % 'Power', 'Periodic', 'Custom'
REMIotaThreshold = .2;


ResultsFolder = check_folder(fullfile(Paths.Results, 'Topographies'));

CacheName = 'Topographies.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'BandLabels', ...
    'ScoringLabels', 'Chanlocs', ...
    'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')

% select metadata files

Metadata.Index = transpose(1:size(Metadata, 1)); % keep track of indexes in topographies
Metadata = Metadata(Metadata.Exists, :);

MetadataUnique = unique_metadata(Metadata, 'Participant', false);


switch lower(PlotType)
    case 'power'
        Topographies = PowerTopographies;
        TypeLabel = 'Power';
    case 'periodic'
        Topographies = PeriodicTopographies;
        TypeLabel = 'Periodic';
    case 'custom'
        Topographies = CustomTopographies;
        TypeLabel = 'Custom';
    otherwise
        error('PlotType must be Power, Periodic, or Custom')
end


Metadata.AgeGroup = repmat({'YoungAdult'}, size(Metadata, 1), 1);
Metadata.AgeGroup(Metadata.Age < 20) = {'Kids'};
Metadata.AgeGroup(Metadata.Age > 40) = {'OlderAdult'};

AgeGroups = {'Kids', 'YoungAdult', 'OlderAdult'};
AgeGroupLabels = {'<20', '20-40', '>40'};

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;


%% all recordings


PlotProps.Colorbar.Location = 'north';
CLimsAll.Custom = [-.03 .2;
   .2 .38;
    .2 .85;
    .2 .6;
    .1 .5;
    .05 .3;
    -.02 .14];
CLimsAll.Periodic = [-.02 .12;
    -.02 .08;
    -.02 .06;
    -.02 .06;
    -.02 .14;
    -.02 .18;
    -.02 .12];
CLimsAll.Power = [-.2 .8;
    -.2 .8;
    -.2 .8;
    -.2 .8;
    -.2 .8;
    -.2 .8;
    -.2 .8];

CLims = CLimsAll.(TypeLabel);

figure('Units','centimeters', 'Position',[0 0 30 30])
Grid = [numel(ScoringLabels)+1, numel(BandLabels)];

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)

        if strcmp(PlotType, 'Custom')
        RecordingIndexes = MetadataUnique.Index(MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}]) > REMIotaThreshold);
        else
RecordingIndexes = MetadataUnique.Index;
        end

        chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);
        Data = squeeze(Topographies(RecordingIndexes, :, StageIdx, BandIdx));

        if all(isnan(Data))
            axis off
            continue
        end

        MeanData = squeeze(mean(Data, 1, 'omitnan'));
        N = sum(any(~isnan(Data), 2));
        chART.plot.eeglab_topoplot(MeanData, Chanlocs, [], CLims(BandIdx, :), ' ', 'Linear', PlotProps)
        chART.plot.topo_corner_text(['N=', num2str(N)])
        colorbar off

        if BandIdx == 1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .15, .5, PlotProps)
        end
        if StageIdx == 1
            title(BandLabels{BandIdx})
        end
    end

    chART.sub_plot([], Grid, [numel(ScoringLabels)+1, BandIdx], [], false, '', PlotProps);
    chART.plot.pretty_colorbar('Linear', CLims(BandIdx, :), 'Log power', PlotProps);
    axis off
end

chART.save_figure([TypeLabel, '_Topographies_All.svg'], ResultsFolder, PlotProps)


%% age groups by band

for BandIdx = 1:numel(BandLabels)
    figure('Units','centimeters', 'Position',[0 0 12 PlotProps.Figure.Width])
    Grid = [numel(ScoringLabels), numel(AgeGroups)];

    for StageIdx = 1:numel(ScoringLabels)
        for AgeIdx = 1:numel(AgeGroups)
            Keep = strcmp(Metadata.AgeGroup, AgeGroups{AgeIdx});

            chART.sub_plot([], Grid, [StageIdx, AgeIdx], [], false, '', PlotProps);
            Data = squeeze(Topographies(Keep, :, StageIdx, BandIdx));
            if isvector(Data); Data = reshape(Data, 1, []); end
            Data(Data == 0) = nan;
            Data = squeeze(mean(Data, 1, 'omitnan'));

            if all(isnan(Data))
                axis off
                continue
            end

            N = nnz(Keep);
            CLim = quantile(Data, [.01 .99]);
            chART.plot.eeglab_topoplot(Data, Chanlocs, [], CLim, '', 'Linear', PlotProps)
            chART.plot.topo_corner_text(['N=', num2str(N)])
            colorbar off

            if AgeIdx == 1
                chART.plot.vertical_text(ScoringLabels{StageIdx}, .15, .5, PlotProps)
            end
            if StageIdx == 1
                title(AgeGroupLabels{AgeIdx})
            end
        end
    end

    chART.save_figure([TypeLabel, '_Topographies_', BandLabels{BandIdx}, '_ByAge.svg'], ResultsFolder, PlotProps)
end


%% rem iota by age

BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = strcmp(ScoringLabels, 'R');
KeepIota = Metadata.R_PeakAmplitude_Iota > REMIotaThreshold;

figure('Units','centimeters', 'Position',[0 0 14 5])
Grid = [1 numel(AgeGroups)];

for AgeIdx = 1:numel(AgeGroups)
    Keep = strcmp(Metadata.AgeGroup, AgeGroups{AgeIdx}) & KeepIota;
    chART.sub_plot([], Grid, [1 AgeIdx], [], false, '', PlotProps);

    Data = squeeze(Topographies(Keep, :, StageIdx, BandIdx));
    if isvector(Data); Data = reshape(Data, 1, []); end
    Data(Data == 0) = nan;
    Data = squeeze(mean(Data, 1, 'omitnan'));

    if all(isnan(Data))
        axis off
        continue
    end

    chART.plot.eeglab_topoplot(Data, Chanlocs, [], quantile(Data, [.01 .99]), '', 'Linear', PlotProps)
    chART.plot.topo_corner_text(['N=', num2str(nnz(Keep))])
    title(AgeGroupLabels{AgeIdx})
end

chART.save_figure([TypeLabel, '_Topographies_REMIotaByAge.svg'], ResultsFolder, PlotProps)
