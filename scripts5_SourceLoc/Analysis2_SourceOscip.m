% Fit parcel REM spectra and summarize periodic power in scalp custom bands.
% Each recording is fitted before arithmetic averaging across participants.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

ProjectDir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(ProjectDir, 'functions', 'gpt'))
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Files = sourceLocFiles(Paths.SourcePower, Parameters);
if ~exist(Paths.ParcelPower, 'dir')
    mkdir(Paths.ParcelPower)
end
if ~exist(Paths.Results, 'dir')
    mkdir(Paths.Results)
end
assert(~isempty(Files), 'No source-power files for the current selection.')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

MapData = struct();
AllParcelMetadata = table();
for RecordingIdx = 1:numel(Files)

    ParcelFile = fullfile(Paths.ParcelPower, Files(RecordingIdx).name);
    UpstreamStamp = [Files(RecordingIdx).bytes, Files(RecordingIdx).datenum];
    StageSettings = Parameters.FOOOF;
    PowerHeader = load(fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name), 'SelectionID');
    ReuseParcelFile = false;
    if exist(ParcelFile, 'file') && ~Parameters.Refresh
        ParcelHeader = load(ParcelFile, 'SelectionID', 'UpstreamStamp', 'StageSettings');
        ReuseParcelFile = isfield(ParcelHeader, 'SelectionID') && ...
            isequal(ParcelHeader.SelectionID, PowerHeader.SelectionID) && ...
            isfield(ParcelHeader, 'UpstreamStamp') && isequal(ParcelHeader.UpstreamStamp, UpstreamStamp) && ...
            isfield(ParcelHeader, 'StageSettings') && isequaln(ParcelHeader.StageSettings, StageSettings);
    end
    if ReuseParcelFile
        load(ParcelFile, 'ParcelPower', 'SelectionID')
    else
        load(fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name), 'SourcePower', 'SelectionID')
        assert(strcmp(SourcePower.Parameters.ProcessingLabel, Parameters.ProcessingLabel), 'Processing branches differ.')
        ParcelPower = sourceloc_parcel_power(SourcePower, Parameters);
        ParcelPower.ParcelIndex = SourcePower.ParcelIndex;
        save(ParcelFile, 'ParcelPower', 'SelectionID', 'UpstreamStamp', 'StageSettings', '-v7.3')
    end

    if RecordingIdx==1
        MapData.BandLabels = ParcelPower.BandLabels;
        MapData.ParcelLabels = ParcelPower.ParcelLabels;
        MapData.Geometry = ParcelPower.Geometry;
        MapData.ParcelIndex = ParcelPower.ParcelIndex;
        MapData.SelectionID = SelectionID;
        MapData.Parameters = Parameters;
        MapData.ProcessingLabel = Parameters.ProcessingLabel;
        MapData.PeriodicPower = nan(numel(Files), numel(MapData.ParcelLabels), numel(MapData.BandLabels));
        MapData.Metadata = ParcelPower.RecordingMetadata;
    else
        assert(isequal(MapData.ParcelLabels, ParcelPower.ParcelLabels), 'Parcel labels differ across recordings.')
        assert(isequal(MapData.BandLabels, ParcelPower.BandLabels), 'Band labels differ across recordings.')
        assert(isequal(MapData.ParcelIndex, ParcelPower.ParcelIndex), 'Atlas mapping differs across recordings.')
        assert(isequal(MapData.Geometry.NormalSurface.pos, ParcelPower.Geometry.NormalSurface.pos), ...
            'Normal surface differs across recordings.')
        MapData.Metadata = [MapData.Metadata; ParcelPower.RecordingMetadata];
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
