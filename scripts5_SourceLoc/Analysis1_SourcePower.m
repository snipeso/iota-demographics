% Calculate source Welch spectra separately for each clean REM epoch.
% Windows never span cuts between the original scoring epochs.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

ProjectDir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(ProjectDir, 'functions', 'gpt'))
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Files = sourceLocFiles(Paths.SourceReconstruction, Parameters);
if ~exist(Paths.SourcePower, 'dir')
    mkdir(Paths.SourcePower)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:numel(Files)

    PowerFile = fullfile(Paths.SourcePower, Files(RecordingIdx).name);
    UpstreamStamp = [Files(RecordingIdx).bytes, Files(RecordingIdx).datenum];
    StageSettings = Parameters.Welch;
    load(fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name), 'Source', 'SelectionID')
    if exist(PowerFile, 'file') && ~Parameters.Refresh
        SavedHeader = load(PowerFile, 'SelectionID', 'UpstreamStamp', 'StageSettings');
        if isfield(SavedHeader, 'SelectionID') && isequal(SavedHeader.SelectionID, SelectionID) && ...
                isfield(SavedHeader, 'UpstreamStamp') && isequal(SavedHeader.UpstreamStamp, UpstreamStamp) && ...
                isfield(SavedHeader, 'StageSettings') && isequaln(SavedHeader.StageSettings, StageSettings)
            continue
        end
    end
    assert(strcmp(Source.Parameters.ProcessingLabel, Parameters.ProcessingLabel), 'Processing branches differ.')
    CleanData = load(Source.CleanFile, 'REMEEG', 'OriginalEpochs', 'SelectionID');
    assert(isequal(CleanData.SelectionID, SelectionID), 'Clean EEG cohort differs from reconstruction.')
    REMEEG = CleanData.REMEEG;
    assert(size(Source.Filters, 2)==size(REMEEG.data, 1), 'Source filters and EEG channels differ.')
    assert(isequal(Source.ChannelLabels(:), {REMEEG.chanlocs.labels}'), ...
        'Source filters and EEG channel order differ.')
    assert(all(isfinite(REMEEG.data(:))), 'Clean REM contains missing samples; do not concatenate them for Welch.')

    nEpochs = size(REMEEG.data, 3);
    nSources = size(Source.Filters, 1);
    [Frequencies, nFrequencies] = oscip.utils.expected_frequencies(Parameters.Welch.WindowLength, REMEEG.srate, false);
    EpochPower = nan(nSources, nEpochs, nFrequencies, 'single');
    ValidSources = all(isfinite(Source.Filters), 2) & any(Source.Filters~=0, 2);
    assert(any(ValidSources), 'No valid source filters.')

    for EpochIdx = 1:nEpochs
        SourceData = double(Source.Filters(ValidSources, :))*double(REMEEG.data(:, :, EpochIdx));
        [Power, Frequencies] = oscip.compute_power(SourceData, REMEEG.srate, ...
            Parameters.Welch.WindowLength, Parameters.Welch.Overlap, false);
        EpochPower(ValidSources, EpochIdx, :) = reshape(single(Power), nnz(ValidSources), 1, []);
    end

    SourcePower = struct();
    SourcePower.EpochPower = EpochPower;
    SourcePower.ValidSources = ValidSources;
    SourcePower.Frequencies = Frequencies;
    SourcePower.OriginalEpochs = CleanData.OriginalEpochs;
    SourcePower.Metadata = Source.Metadata;
    SourcePower.CustomBands = Source.CustomBands;
    SourcePower.ParcelIndex = Source.ParcelIndex;
    SourcePower.ParcelLabels = Source.ParcelLabels;
    SourcePower.Geometry = Source.Geometry;
    SourcePower.Parameters = Source.Parameters;
    SourcePower.Welch = Parameters.Welch;
    SourcePower.CleanMinutes = nEpochs*size(REMEEG.data, 2)/REMEEG.srate/60;
    if isfield(Source, 'SelectionID')
        SourcePower.SelectionID = Source.SelectionID;
    end

    save(PowerFile, 'SourcePower', 'SelectionID', 'UpstreamStamp', 'StageSettings', '-v7.3')
    disp(['Finished ', Files(RecordingIdx).name])
end
