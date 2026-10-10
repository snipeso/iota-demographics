% Select ten eligible participants and save the last 20-30 clean REM minutes.
clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = false;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Destination = check_folder(Paths.CleanREM);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Select recordings

load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata')
KeepRecordings = strcmp(string(Metadata.Lab), Parameters.Selection.Lab) & ...
    Metadata.Age >= Parameters.Selection.AgeRange(1) & ...
    Metadata.Age <= Parameters.Selection.AgeRange(2) & ...
    Metadata.TimeREM >= Parameters.REM.MinMinutes & ...
    Metadata.R_PeakAmplitude_Iota > Parameters.Selection.MinIotaAmplitude & ...
    isfinite(Metadata.R_PeakBandwidth_Iota) & ...
    isfinite(Metadata.R_PeakAmplitude_Iota);
% Mark the strongest eligible recording for each of the top ten participants.
EligibleIndexes = find(KeepRecordings);
[~, AmplitudeOrder] = sort(Metadata.R_PeakAmplitude_Iota(EligibleIndexes), 'descend');
EligibleIndexes = EligibleIndexes(AmplitudeOrder);
[~, ParticipantIndexes] = unique(Metadata.Participant(EligibleIndexes), 'stable');
SelectedIndexes = EligibleIndexes(ParticipantIndexes);
SelectedIndexes = SelectedIndexes(1:min(numel(SelectedIndexes), Parameters.Selection.MaxParticipants));
Metadata.SourceLocSelected = zeros(height(Metadata), 1);
Metadata.SourceLocSelected(SelectedIndexes) = 1;
nRecordings = height(Metadata);
Metadata.AvailableCleanREMMinutes = nan(height(Metadata), 1);
Metadata.RetainedREMMinutes = nan(height(Metadata), 1);
Metadata.EnoughCleanREM = false(height(Metadata), 1);
Metadata.EnoughChannels = false(height(Metadata), 1);
disp(['Selected ', num2str(nnz(Metadata.SourceLocSelected)), ' participants'])

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings
    if Metadata.SourceLocSelected(RecordingIdx) ~= 1
        continue
    end
    MetadataRow = Metadata(RecordingIdx, :);
    [EEGFile, Dataset] = filepath_from_metadata(Paths.UncleanEEG, MetadataRow, 1);
    ArtefactFile = filepath_from_metadata(Paths.Artefacts, MetadataRow, 1);
    [~, Filename] = fileparts(EEGFile);
    Filename = [Filename, '_', Parameters.ProcessingLabel, '.mat'];
    DestinationFile = fullfile(Destination, Filename);
    if exist(DestinationFile, 'file') && ~Refresh
        disp(['Already did ', Filename])
        continue
    end

    load(EEGFile, 'EEG', 'Scoring')
    load(ArtefactFile, 'Artefacts', 'Chanlocs')
    [REMEEG, OriginalEpochs, CleanREMMinutes, MontageChanlocs, RemovedChannels] = sourceLocREMSelection( ...
        EEG, Scoring, Artefacts, Chanlocs, Dataset, Parameters);
    clear EEG
    EpochLength = Parameters.EpochLengths.(Dataset);
    MetadataRow.AvailableCleanREMMinutes = CleanREMMinutes;
    MetadataRow.RetainedREMMinutes = numel(OriginalEpochs)*EpochLength/60;
    MetadataRow.EnoughCleanREM = MetadataRow.RetainedREMMinutes >= Parameters.REM.MinMinutes;
    MetadataRow.EnoughChannels = REMEEG.nbchan >= Parameters.MinChannels;
    Metadata(RecordingIdx, :) = MetadataRow;
    if ~MetadataRow.EnoughCleanREM
        disp(['Not enough clean REM: ', EEGFile])
        continue
    end
    if ~MetadataRow.EnoughChannels
        disp(['Too few channels remain: ', EEGFile])
        continue
    end

    CustomBands = oscip.utils.bandtable2struct(MetadataRow, Parameters.Bands, ...
        {Parameters.CustomBands.ScoringLabel}, []);
    % Cut-only REMEEG stays unchanged for manual comparison with ICAEEG.
    REMEEG = eeg_checkset(REMEEG);
    [ICAEEG, Cleaning] = sourceLocCleanREM(REMEEG, Dataset, Parameters);
    % Set a breakpoint here to inspect REMEEG and ICAEEG before saving.
    OriginalSamples = [(OriginalEpochs(:)-1)*round(EpochLength*REMEEG.srate)+1, ...
        OriginalEpochs(:)*round(EpochLength*REMEEG.srate)];
    ProcessingLabel = Parameters.ProcessingLabel;
    save(DestinationFile, 'REMEEG', 'ICAEEG', 'MetadataRow', 'CustomBands', 'OriginalEpochs', ...
        'OriginalSamples', 'Cleaning', 'MontageChanlocs', 'RemovedChannels', ...
        'EpochLength', 'Parameters', ...
        'ProcessingLabel', 'EEGFile', 'ArtefactFile', '-v7.3')
    disp(['Finished ', Filename])
end
