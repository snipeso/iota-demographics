% Calculate source Welch spectra separately for each clean REM epoch.
% Windows never span cuts between the original scoring epochs.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Refresh = false;

WindowLength = Parameters.Welch.WindowLength;
Overlap = Parameters.Welch.Overlap;

%%% files
Files = dir(fullfile(Paths.SourceReconstruction, ['*_', Parameters.ProcessingLabel, '.mat']));
check_folder(Paths.SourcePower)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

nRecordings = numel(Files);
for RecordingIdx = 1:nRecordings

    PowerFile = fullfile(Paths.SourcePower, Files(RecordingIdx).name);
    if exist(PowerFile, 'file') && ~Refresh
        disp(['Already did ', Files(RecordingIdx).name])
        continue
    end
    %%% load reconstruction and clean REM
    Filepath = fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name);
    load(Filepath, 'Source')
    if isfield(Source, 'MetadataRow')
        MetadataRow = Source.MetadataRow;
    elseif isfield(Source, 'Metadata')
        MetadataRow = Source.Metadata;
    else
        error('SourceLoc:MissingMetadata', 'No recording metadata found in %s.', Files(RecordingIdx).name)
    end
    load(Source.CleanFile, 'ICAEEG', 'OriginalEpochs', 'EpochLength')

    Filters = Source.Filters;
    CustomBands = Source.CustomBands;
    ParcelIndex = Source.ParcelIndex;
    ParcelLabels = Source.ParcelLabels;
    Geometry = Source.Geometry;
    CleanFile = Source.CleanFile;
    ReconstructionParameters = Source.Parameters;
    clear Source

    %%% calculate epoch spectra
    EpochPoints = round(EpochLength*ICAEEG.srate);
    nEpochs = numel(OriginalEpochs);
    nSources = size(Filters, 1);
    [Frequencies, nFrequencies] = oscip.utils.expected_frequencies(WindowLength, ICAEEG.srate, false);
    EpochPower = nan(nSources, nEpochs, nFrequencies, 'single');
    ValidSources = all(isfinite(Filters), 2) & any(Filters~=0, 2);
    if ~any(ValidSources)
        warning(['No valid source filters: ', Files(RecordingIdx).name])
        continue
    end

    for EpochIdx = 1:nEpochs
        Points = (EpochIdx-1)*EpochPoints+(1:EpochPoints);
        SourceData = double(Filters(ValidSources, :))*double(ICAEEG.data(:, Points));
        [Power, Frequencies] = oscip.compute_power(SourceData, ICAEEG.srate, ...
            WindowLength, Overlap, false);
        EpochPower(ValidSources, EpochIdx, :) = reshape(single(Power), nnz(ValidSources), 1, []);
    end

    %%% save
    CleanMinutes = size(ICAEEG.data, 2)/ICAEEG.srate/60;
    save(PowerFile, 'EpochPower', 'Frequencies', 'ValidSources', ...
        'OriginalEpochs', 'EpochLength', 'MetadataRow', 'CustomBands', ...
        'ParcelIndex', 'ParcelLabels', 'Geometry', 'CleanMinutes', ...
        'CleanFile', 'Parameters', 'ReconstructionParameters', '-v7.3')
    disp(['Finished ', Files(RecordingIdx).name])
end
