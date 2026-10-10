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
    Metadata.R_PeakBandwidth_Iota < Parameters.Selection.MaxIotaBandwidth & ...
    isfinite(Metadata.R_PeakBandwidth_Iota) & ...
    isfinite(Metadata.R_PeakAmplitude_Iota);
Metadata = Metadata(KeepRecordings, :);
Metadata = sortrows(Metadata, {'R_PeakAmplitude_Iota', 'Participant', 'Session'}, ...
    {'descend', 'ascend', 'ascend'});
Metadata.AvailableCleanREMMinutes = nan(height(Metadata), 1);
Metadata.RetainedREMMinutes = nan(height(Metadata), 1);
Metadata.EnoughCleanREM = false(height(Metadata), 1);
Metadata.EnoughChannels = false(height(Metadata), 1);
Recordings = Metadata;
SelectedParticipants = strings(0, 1);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:height(Recordings)
    if numel(SelectedParticipants) >= Parameters.Selection.MaxParticipants
        break
    end
    Metadata = Recordings(RecordingIdx, :);
    Participant = string(Metadata.Participant);
    if ismember(Participant, SelectedParticipants)
        continue
    end
    [EEGFile, Dataset] = filepath_from_metadata(Paths.UncleanEEG, Metadata, 1);
    ArtefactFile = filepath_from_metadata(Paths.Artefacts, Metadata, 1);
    [~, Filename] = fileparts(EEGFile);
    Filename = [Filename, '_', Parameters.ProcessingLabel, '.mat'];
    DestinationFile = fullfile(Destination, Filename);
    if exist(DestinationFile, 'file') && ~Refresh
        disp(['Already did ', Filename])
        SelectedParticipants(end+1, 1) = Participant;
        continue
    end

    load(EEGFile, 'EEG', 'Scoring')
    load(ArtefactFile, 'Artefacts', 'Chanlocs')
    [REMEEG, OriginalEpochs, CleanREMMinutes, MontageChanlocs, RemovedChannels] = sourceLocREMSelection( ...
        EEG, Scoring, Artefacts, Chanlocs, Dataset, Parameters);
    clear EEG
    EpochLength = Parameters.EpochLengths.(Dataset);
    Metadata.AvailableCleanREMMinutes = CleanREMMinutes;
    Metadata.RetainedREMMinutes = numel(OriginalEpochs)*EpochLength/60;
    Metadata.EnoughCleanREM = Metadata.RetainedREMMinutes >= Parameters.REM.MinMinutes;
    Metadata.EnoughChannels = REMEEG.nbchan >= Parameters.MinChannels;
    Recordings(RecordingIdx, :) = Metadata;
    if ~Metadata.EnoughCleanREM
        disp(['Not enough clean REM: ', EEGFile])
        continue
    end
    if ~Metadata.EnoughChannels
        disp(['Too few channels remain: ', EEGFile])
        continue
    end

    CustomBands = oscip.utils.bandtable2struct(Metadata, Parameters.Bands, ...
        {Parameters.CustomBands.ScoringLabel}, []);
    % Cut-only REMEEG stays unchanged for manual comparison with ICAEEG.
    REMEEG = eeg_checkset(REMEEG);
    [ICAEEG, Cleaning] = sourceLocCleanREM(REMEEG, Dataset, Parameters);
    % Set a breakpoint here to inspect REMEEG and ICAEEG before saving.
    OriginalSamples = [(OriginalEpochs(:)-1)*round(EpochLength*REMEEG.srate)+1, ...
        OriginalEpochs(:)*round(EpochLength*REMEEG.srate)];
    ProcessingLabel = Parameters.ProcessingLabel;
    save(DestinationFile, 'REMEEG', 'ICAEEG', 'Metadata', 'CustomBands', 'OriginalEpochs', ...
        'OriginalSamples', 'Cleaning', 'MontageChanlocs', 'RemovedChannels', ...
        'EpochLength', 'Parameters', ...
        'ProcessingLabel', 'EEGFile', 'ArtefactFile', '-v7.3')
    SelectedParticipants(end+1, 1) = Participant;
    disp(['Finished ', Filename])
end

disp(['Selected ', num2str(numel(SelectedParticipants)), ' participants'])
