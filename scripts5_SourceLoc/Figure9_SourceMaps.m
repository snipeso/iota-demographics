clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = true;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'Figure9'));
PlotProps = Parameters.PlotProps.Manuscript;
ProcessingLabel = Parameters.ProcessingLabel;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

MapFile = fullfile(Paths.Results, ['MapData_' ProcessingLabel '.mat']);
load(MapFile, 'MapData')
MapStamp = dir(MapFile);
SelectionData = load(fullfile(Paths.CleanREM, 'Selection.mat'), 'SelectionID');
assert(isequal(MapData.SelectionID, SelectionData.SelectionID), ...
    'Maps belong to an earlier cohort; rerun the analysis stages.')

if ~strcmp(MapData.ProcessingLabel, ProcessingLabel)
    error('Source maps and selected ICA branch do not match.')
end

% Prep1 selects one recording per participant. Do not let repeated sessions
% receive extra weight if files were subsequently added by hand.
ParticipantKeys = string(MapData.Metadata.Participant);
if numel(unique(ParticipantKeys)) ~= numel(ParticipantKeys)
    error('Source maps contain repeated participants. Rebuild the selected cohort.')
end

GroupPower = reshape(mean(MapData.PeriodicPower, 1, 'omitnan'), ...
    numel(MapData.ParcelLabels), numel(MapData.BandLabels));
ValidParticipants = reshape(sum(isfinite(MapData.PeriodicPower), 1), ...
    numel(MapData.ParcelLabels), numel(MapData.BandLabels));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for BandIdx = 1:numel(MapData.BandLabels)

    BandLabel = char(string(MapData.BandLabels(BandIdx)));
    if iscell(MapData.BandLabels)
        BandLabel = MapData.BandLabels{BandIdx};
    end
    FileLabel = ['Figure9_' BandLabel '_' ProcessingLabel];
    SavedOutputs = dir(fullfile(MainResultsFolder, [FileLabel '*']));
    ExpectedOutputs = {[FileLabel '.tif'], [FileLabel '.fig'], ...
        [FileLabel '_AllAreas.csv'], [FileLabel '_Top10.csv']};
    SavedOutputs = SavedOutputs(ismember({SavedOutputs.name}, ExpectedOutputs));
    if ~Refresh && numel(SavedOutputs)==numel(ExpectedOutputs) && ...
            all([SavedOutputs.datenum]>=MapStamp.datenum)
        continue
    end

    Parcel = string(MapData.ParcelLabels(:));
    CustomPeriodicPower = GroupPower(:, BandIdx);
    NParticipants = ValidParticipants(:, BandIdx);
    ParcelTable = table(Parcel, CustomPeriodicPower, NParticipants);

    % A missing scalp band or failed fit is missing, never zero. A valid fit
    % without a newly detected parcel peak remains part of the average.
    TopAreas = ParcelTable(isfinite(ParcelTable.CustomPeriodicPower), :);
    TopAreas = sortrows(TopAreas, 'CustomPeriodicPower', 'descend');
    TopAreas = TopAreas(1:min(10, height(TopAreas)), :);
    TopAreas.Rank = (1:height(TopAreas))';
    TopAreas = movevars(TopAreas, 'Rank', 'Before', 'Parcel');

    writetable(ParcelTable, fullfile(MainResultsFolder, [FileLabel '_AllAreas.csv']))
    writetable(TopAreas, fullfile(MainResultsFolder, [FileLabel '_Top10.csv']))

    Figure = sourceloc_plot_maps(MapData.Geometry, MapData.ParcelIndex, ...
        CustomPeriodicPower, BandLabel, PlotProps);
    chART.save_figure([FileLabel '.tif'], MainResultsFolder, PlotProps)
    savefig(Figure, fullfile(MainResultsFolder, [FileLabel '.fig']))
    close(Figure)

end

save(fullfile(MainResultsFolder, ['GroupSourceMaps_' ProcessingLabel '.mat']), ...
    'GroupPower', 'ValidParticipants', 'MapData', 'Parameters', '-v7.3')
