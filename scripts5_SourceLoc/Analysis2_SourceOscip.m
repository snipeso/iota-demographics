% Fit parcel stage spectra and summarize periodic power in every band.
% Each recording is fitted before arithmetic averaging across participants.

clear
clc


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = true;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Files = oscip.list_filenames(Paths.SourcePower, '.mat');
Files = Files(endsWith(Files, ['_', Parameters.ProcessingLabel, '.mat']));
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

    Filename = Files{RecordingIdx};
    ParcelFile = fullfile(Paths.ParcelPower, Filename);
    if exist(ParcelFile, 'file') && ~Refresh
        load(ParcelFile, 'ParcelPower')
    else
        Filepath = fullfile(Paths.SourcePower, Filename);
        SavedVariables = who('-file', Filepath);
        if ismember('EpochPower', SavedVariables)
            load(Filepath, 'EpochPower', 'Frequencies', ...
                'ParcelIndex', 'ParcelLabels', 'Geometry', 'CustomBands', ...
                'MetadataRow', 'OriginalEpochs', 'CleanMinutes')
        else
            % Read source-power files saved before the named-variable format.
            load(Filepath, 'SourcePower')
            EpochPower = SourcePower.EpochPower;
            Frequencies = SourcePower.Frequencies;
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
        % TargetBand selects participants only; summarize all configured bands.
        % Rebuild intervals here so existing broadband spectra can be reused.
        if Parameters.UseCustomBand
            CustomBands = oscip.utils.bandtable2struct(MetadataRow, Parameters.Bands, ...
                {Parameters.SleepStage}, []);
        else
            CustomBands = Parameters.Bands;
        end
        ParcelPower = sourceloc_parcel_power(EpochPower, Frequencies, ...
            ParcelIndex, ParcelLabels, Geometry, CustomBands, MetadataRow, ...
            OriginalEpochs, CleanMinutes, Parameters);
        save(ParcelFile, 'ParcelPower', '-v7.3')
    end

    % Apply current anatomical exclusions to older cached parcel results too.
    ExcludedParcels = contains(string(ParcelPower.ParcelLabels(:)), ...
        Parameters.Source.ExcludedParcelLabels, 'IgnoreCase', true);
    ParcelPower.CustomPeriodicPower(ExcludedParcels, :) = nan;
    ParcelPower.PeriodicPower(ExcludedParcels, :) = nan;
    ParcelPower.ParcelIndex(ismember(ParcelPower.ParcelIndex, find(ExcludedParcels))) = 0;
    ParcelPower.Geometry.ParcelIndex = ParcelPower.ParcelIndex;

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
        MapData.SleepStage = Parameters.SleepStage;
        MapData.TargetBand = Parameters.TargetBand;
        MapData.FrequenciesPeriodic = ParcelPower.FrequenciesPeriodic;
        MapData.PeriodicSpectra = nan(numel(Files), numel(MapData.ParcelLabels), ...
            numel(MapData.FrequenciesPeriodic));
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
    if ~isequal(MapData.FrequenciesPeriodic(:), ParcelPower.FrequenciesPeriodic(:))
        error('Periodic spectrum frequencies differ across recordings.')
    end
    ParcelSpectra = ParcelPower.PeriodicPower;
    % Use the same valid-fit rule as the band-power summaries.
    ValidParcelFits = ParcelPower.Metadata.([Parameters.SleepStage '_FitValid']);
    ParcelSpectra(~ValidParcelFits, :) = nan;
    MapData.PeriodicSpectra(RecordingIdx, :, :) = reshape(ParcelSpectra, ...
        1, numel(MapData.ParcelLabels), numel(MapData.FrequenciesPeriodic));
    AllParcelMetadata = [AllParcelMetadata; ParcelPower.Metadata(~ExcludedParcels, :)];
    disp(['Finished ', Filename])
end

MapData.GroupPower = reshape(mean(MapData.PeriodicPower, 1, 'omitnan'), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
MapData.ValidRecordings = reshape(sum(isfinite(MapData.PeriodicPower), 1), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
save(fullfile(Paths.Results, ['MapData_', Parameters.ProcessingLabel, '.mat']), 'MapData', '-v7.3')
save(fullfile(Paths.Results, ['AllParcelMetadata_', Parameters.ProcessingLabel, '.mat']), 'AllParcelMetadata', 'Parameters')
writetable(AllParcelMetadata, fullfile(Paths.Results, ['AllParcelMetadata_', Parameters.ProcessingLabel, '.csv']))
