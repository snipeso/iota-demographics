% Calculate source Welch spectra separately for each clean stage epoch.
% Windows never span cuts between the original scoring epochs.

clear
clc


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Refresh = false;

WelchWindowLength = Parameters.Welch.WindowLength;
WelchOverlap = Parameters.Welch.Overlap;

%%% files
Files = oscip.list_filenames(Paths.SourceReconstruction, '.mat');
Files = Files(endsWith(Files, ['_', Parameters.ProcessingLabel, '.mat']));
check_folder(Paths.SourcePower)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

nRecordings = numel(Files);
for RecordingIdx = 1:nRecordings

    Filename = Files{RecordingIdx};
    PowerFile = fullfile(Paths.SourcePower, Filename);
    if exist(PowerFile, 'file') && ~Refresh
        disp(['Already did ', Filename])
        continue
    end
    %%% load reconstruction and clean stage
    Filepath = fullfile(Paths.SourceReconstruction, Filename);
    SavedVariables = who('-file', Filepath);
    if ismember('SourceFilters', SavedVariables)
        load(Filepath, 'SourceFilters', 'CleanFile', 'MetadataRow', 'CustomBands', ...
            'ParcelIndex', 'ParcelLabels', 'Geometry', 'ReconstructionParameters')
    elseif ismember('Filters', SavedVariables)
        load(Filepath, 'Filters', 'CleanFile', 'MetadataRow', 'CustomBands', ...
            'ParcelIndex', 'ParcelLabels', 'Geometry', 'ReconstructionParameters')
        SourceFilters = Filters;
        clear Filters
    else
        % Read older Prep2 files; new files save the filters directly.
        load(Filepath, 'Source')
        SourceFilters = Source.Filters;
        CleanFile = Source.CleanFile;
        MetadataRow = Source.Metadata;
        CustomBands = Source.CustomBands;
        ParcelIndex = Source.ParcelIndex;
        ParcelLabels = Source.ParcelLabels;
        Geometry = Source.Geometry;
        ReconstructionParameters = Source.Parameters;
        clear Source
    end
    load(CleanFile, 'ICAEEG', 'OriginalEpochs', 'EpochLength')

    %%% calculate epoch spectra
    SourceData = double(SourceFilters)*double(ICAEEG.data);
    % Supply the next epoch start required by oscip's endpoint indexing.
    % This unused column keeps the final complete epoch in the output.
    SourceData(:, end+1) = nan;
    [EpochPower, Frequencies] = oscip.compute_power_on_epochs(SourceData, ...
        ICAEEG.srate, EpochLength, WelchWindowLength, WelchOverlap, false);
    EpochPower = single(EpochPower);
    clear SourceData

    %%% save
    CleanMinutes = size(ICAEEG.data, 2)/ICAEEG.srate/60;
    save(PowerFile, 'EpochPower', 'Frequencies', ...
        'OriginalEpochs', 'EpochLength', 'MetadataRow', 'CustomBands', ...
        'ParcelIndex', 'ParcelLabels', 'Geometry', 'CleanMinutes', ...
        'CleanFile', 'Parameters', 'ReconstructionParameters', '-v7.3')
    disp(['Finished ', Filename])
end
