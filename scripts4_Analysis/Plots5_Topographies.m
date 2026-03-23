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

Metadata.AgeGroup = repmat({'YoungAdult'}, size(Metadata, 1), 1);
Metadata.AgeGroup(Metadata.Age < 20) = {'Kids'};
Metadata.AgeGroup(Metadata.Age > 40) = {'OlderAdult'};

AgeGroups = {'Kids', 'YoungAdult', 'OlderAdult'};
AgeGroupLabels = {'<20', '20-40', '>40'};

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




PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;


%% all recordings

PlotProps.Colorbar.Location = 'north';

AverageTopographies = nan(numel(Chanlocs), numel(ScoringLabels), numel(BandLabels));
NTopographies = zeros(numel(ScoringLabels), numel(BandLabels));

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)
        if strcmp(PlotType, 'Custom')
            RecordingIndexes = MetadataUnique.Index(MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}]) > REMIotaThreshold);
        else
            RecordingIndexes = MetadataUnique.Index;
        end

        Data = squeeze(Topographies(RecordingIndexes, :, StageIdx, BandIdx));
        if isempty(Data) || all(isnan(Data(:)))
            continue
        end

        AverageTopographies(:, StageIdx, BandIdx) = squeeze(mean(Data, 1, 'omitnan'));
        NTopographies(StageIdx, BandIdx) = sum(any(~isnan(Data), 2));
    end
end

[~, CLims] = plot_topography_grid(AverageTopographies, Chanlocs, ScoringLabels, BandLabels, 'col', PlotProps, NTopographies);

chART.save_figure([TypeLabel, '_Topographies_All.svg'], ResultsFolder, PlotProps)


%% age groups by band

close all

for BandIdx = 1:numel(BandLabels)
    AverageTopographies = nan(numel(Chanlocs), numel(ScoringLabels), numel(AgeGroups));
    NTopographies = zeros(numel(ScoringLabels), numel(AgeGroups));

    for StageIdx = 1:numel(ScoringLabels)
        for AgeIdx = 1:numel(AgeGroups)

            if strcmp(PlotType, 'Custom')
                RecordingIndexes = MetadataUnique.Index(...
                    MetadataUnique.([ScoringLabels{StageIdx}, '_PeakAmplitude_', BandLabels{BandIdx}]) > REMIotaThreshold & ...
                    strcmp(MetadataUnique.AgeGroup, AgeGroups{AgeIdx}));
            else
                RecordingIndexes = MetadataUnique.Index( strcmp(MetadataUnique.AgeGroup, AgeGroups{AgeIdx}));
            end

            Data = squeeze(Topographies(RecordingIndexes, :, StageIdx, BandIdx));

            if isempty(Data) || all(isnan(Data(:)))
                continue
            end

            AverageTopographies(:, StageIdx, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
            NTopographies(StageIdx, AgeIdx) = nnz(RecordingIndexes);
        end
    end

    plot_topography_grid(AverageTopographies, Chanlocs, ScoringLabels, AgeGroupLabels, 'row', PlotProps, NTopographies);

    chART.save_figure([TypeLabel, '_Topographies_', BandLabels{BandIdx}, '_ByAge.svg'], ResultsFolder, PlotProps)
end


%% rem iota by age

BandIdx = strcmp(BandLabels, 'Iota');
StageIdx = strcmp(ScoringLabels, 'R');
KeepIota = Metadata.R_PeakAmplitude_Iota > REMIotaThreshold;

AverageTopographies = nan(numel(Chanlocs), 1, numel(AgeGroups));
NTopographies = zeros(1, numel(AgeGroups));

for AgeIdx = 1:numel(AgeGroups)
    Keep = strcmp(Metadata.AgeGroup, AgeGroups{AgeIdx}) & KeepIota;
    Data = squeeze(Topographies(Keep, :, StageIdx, BandIdx));
    if isempty(Data) || all(isnan(Data(:)))
        continue
    end

    AverageTopographies(:, 1, AgeIdx) = squeeze(mean(Data, 1, 'omitnan'));
    NTopographies(1, AgeIdx) = nnz(Keep);
end

plot_topography_grid(AverageTopographies, Chanlocs, {''}, AgeGroupLabels, '', PlotProps, NTopographies);

chART.save_figure([TypeLabel, '_Topographies_REMIotaByAge.svg'], ResultsFolder, PlotProps)



% get Iota channels

[~, MaxCh] = maxk(squeeze(mean(AverageTopographies, 3, 'omitnan')), 10);

AllLabels = {Chanlocs.labels};
disp(['Top iota channels: ', AllLabels(MaxCh)])