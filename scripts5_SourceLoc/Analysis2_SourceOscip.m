% Fit parcel REM spectra and summarize periodic power in scalp custom bands.
% Each recording is fitted before arithmetic averaging across participants.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = false;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Files = dir(fullfile(Paths.SourcePower, ['*_', Parameters.ProcessingLabel, '.mat']));
if ~exist(Paths.ParcelPower, 'dir')
    mkdir(Paths.ParcelPower)
end
if ~exist(Paths.Results, 'dir')
    mkdir(Paths.Results)
end
assert(~isempty(Files), 'No source-power files found.')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

MapData = struct();
AllParcelMetadata = table();
for RecordingIdx = 1:numel(Files)

    ParcelFile = fullfile(Paths.ParcelPower, Files(RecordingIdx).name);
    if exist(ParcelFile, 'file') && ~Refresh
        load(ParcelFile, 'ParcelPower')
    else
        Filepath = fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name);
        SavedVariables = who('-file', Filepath);
        if ismember('EpochPower', SavedVariables)
            load(Filepath, 'EpochPower', 'Frequencies', 'ValidSources', ...
                'ParcelIndex', 'ParcelLabels', 'Geometry', 'CustomBands', ...
                'MetadataRow', 'OriginalEpochs', 'CleanMinutes')
        else
            % Read source-power files saved before the named-variable format.
            load(Filepath, 'SourcePower')
            EpochPower = SourcePower.EpochPower;
            Frequencies = SourcePower.Frequencies;
            ValidSources = SourcePower.ValidSources;
            ParcelIndex = SourcePower.ParcelIndex;
            ParcelLabels = SourcePower.ParcelLabels;
            Geometry = SourcePower.Geometry;
            CustomBands = SourcePower.CustomBands;
            OriginalEpochs = SourcePower.OriginalEpochs;
            CleanMinutes = SourcePower.CleanMinutes;
            if isfield(SourcePower, 'MetadataRow')
                MetadataRow = SourcePower.MetadataRow;
            else
                MetadataRow = SourcePower.Metadata;
            end
            clear SourcePower
        end
        ParcelPower = sourceloc_parcel_power(EpochPower, Frequencies, ValidSources, ...
            ParcelIndex, ParcelLabels, Geometry, CustomBands, MetadataRow, ...
            OriginalEpochs, CleanMinutes, Parameters);
        ParcelPower.ParcelIndex = ParcelIndex;
        save(ParcelFile, 'ParcelPower', '-v7.3')
    end

    if isfield(ParcelPower, 'MetadataRow')
        MetadataRow = ParcelPower.MetadataRow;
    elseif isfield(ParcelPower, 'RecordingMetadata')
        MetadataRow = ParcelPower.RecordingMetadata;
    else
        error('SourceLoc:MissingMetadata', 'No recording metadata found in %s.', ParcelFile)
    end
    assert(istable(MetadataRow) && height(MetadataRow) == 1, ...
        'Expected metadata for exactly one parcel-power recording.')

    if RecordingIdx==1
        MapData.BandLabels = ParcelPower.BandLabels;
        MapData.ParcelLabels = ParcelPower.ParcelLabels;
        MapData.Geometry = ParcelPower.Geometry;
        MapData.ParcelIndex = ParcelPower.ParcelIndex;
        MapData.Parameters = Parameters;
        MapData.ProcessingLabel = Parameters.ProcessingLabel;
        MapData.PeriodicPower = nan(numel(Files), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
        MapData.Metadata = MetadataRow;
    else
        assert(isequal(MapData.ParcelLabels, ParcelPower.ParcelLabels), 'Parcel labels differ across recordings.')
        assert(isequal(MapData.BandLabels, ParcelPower.BandLabels), 'Band labels differ across recordings.')
        assert(isequal(MapData.ParcelIndex, ParcelPower.ParcelIndex), 'Atlas mapping differs across recordings.')
        assert(isequal(MapData.Geometry.NormalSurface.pos, ParcelPower.Geometry.NormalSurface.pos), ...
            'Normal surface differs across recordings.')
        MapData.Metadata = [MapData.Metadata; MetadataRow];
    end
    MapData.PeriodicPower(RecordingIdx, :, :) = reshape(ParcelPower.CustomPeriodicPower, ...
        1, numel(MapData.ParcelLabels), numel(MapData.BandLabels));
    AllParcelMetadata = [AllParcelMetadata; ParcelPower.Metadata];
    disp(['Finished ', Files(RecordingIdx).name])
end

MapData.GroupPower = reshape(mean(MapData.PeriodicPower, 1, 'omitnan'), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
MapData.ValidRecordings = reshape(sum(isfinite(MapData.PeriodicPower), 1), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
save(fullfile(Paths.Results, ['MapData_', Parameters.ProcessingLabel, '.mat']), 'MapData', '-v7.3')
save(fullfile(Paths.Results, ['AllParcelMetadata_', Parameters.ProcessingLabel, '.mat']), 'AllParcelMetadata', 'Parameters')
writetable(AllParcelMetadata, fullfile(Paths.Results, ['AllParcelMetadata_', Parameters.ProcessingLabel, '.csv']))
