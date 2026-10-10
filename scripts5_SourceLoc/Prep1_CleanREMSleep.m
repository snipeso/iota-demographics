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

load(Paths.Metadata, 'Metadata')
KeepRecordings = strcmp(string(Metadata.Lab), Parameters.Selection.Lab) & ...
    Metadata.Age >= Parameters.Selection.AgeRange(1) & ...
    Metadata.Age <= Parameters.Selection.AgeRange(2) & ...
    Metadata.R_PeakAmplitude_Iota > Parameters.Selection.MinIotaAmplitude & ...
    isfinite(Metadata.R_PeakAmplitude_Iota);
Metadata = Metadata(KeepRecordings, :);
Metadata = sortrows(Metadata, {'R_PeakAmplitude_Iota', 'Participant', 'Session'}, ...
    {'descend', 'ascend', 'ascend'});
Metadata.AvailableCleanREMMinutes = nan(height(Metadata), 1);
Metadata.RetainedREMMinutes = nan(height(Metadata), 1);
Metadata.EnoughCleanREM = false(height(Metadata), 1);
KeepRecordings = false(height(Metadata), 1);
SelectedParticipants = strings(0, 1);

% Check artifact-based eligibility before the expensive cleaning loop.
for RecordingIdx = 1:height(Metadata)
    if numel(SelectedParticipants) >= Parameters.Selection.MaxParticipants
        break
    end
    Participant = string(Metadata.Participant(RecordingIdx));
    if ismember(Participant, SelectedParticipants)
        continue
    end
    try
        [EEGFile, Dataset] = filepath_from_metadata(Paths.UncleanEEG, Metadata, RecordingIdx);
        ArtefactFile = filepath_from_metadata(Paths.Artefacts, Metadata, RecordingIdx);
        load(EEGFile, 'EEG', 'Scoring')
        load(ArtefactFile, 'AllArtefacts', 'ArtefactLabels', 'Chanlocs')
        [~, ~, OriginalEpochs, CleanREMMinutes] = sourceLocREMSelection(EEG, Scoring, ...
            AllArtefacts, ArtefactLabels, Chanlocs, Dataset, Parameters);
        EpochLength = Parameters.EpochLengths.(Dataset);
        Metadata.AvailableCleanREMMinutes(RecordingIdx) = CleanREMMinutes;
        Metadata.RetainedREMMinutes(RecordingIdx) = numel(OriginalEpochs)*EpochLength/60;
        Metadata.EnoughCleanREM(RecordingIdx) = CleanREMMinutes >= Parameters.REM.MinMinutes;
        if ~Metadata.EnoughCleanREM(RecordingIdx)
            disp(['Not enough clean REM: ', EEGFile])
            continue
        end
        KeepRecordings(RecordingIdx) = true;
        SelectedParticipants(end+1, 1) = Participant;
    catch RecordingError
        warning('SourceLoc:SelectionFailed', '%s', RecordingError.message)
    end
end

Recordings = Metadata(KeepRecordings, :);
nRecordings = height(Recordings);
disp(['Selected ', num2str(nRecordings), ' eligible participants'])

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings
    Metadata = Recordings(RecordingIdx, :);
    [EEGFile, Dataset] = filepath_from_metadata(Paths.UncleanEEG, Metadata, 1);
    ArtefactFile = filepath_from_metadata(Paths.Artefacts, Metadata, 1);
    [~, Filename] = fileparts(EEGFile);
    Filename = [Filename, '_', Parameters.ProcessingLabel, '.mat'];
    DestinationFile = fullfile(Destination, Filename);
    if exist(DestinationFile, 'file') && ~Refresh
        disp(['Already did ', Filename])
        continue
    end

    try
        load(EEGFile, 'EEG', 'Scoring')
        load(ArtefactFile, 'AllArtefacts', 'ArtefactLabels', 'Chanlocs')
        [EEG, Artefacts, OriginalEpochs, CleanREMMinutes, MontageChanlocs, RemovedChannels] = sourceLocREMSelection( ...
            EEG, Scoring, AllArtefacts, ArtefactLabels, Chanlocs, Dataset, Parameters);
        assert(CleanREMMinutes >= Parameters.REM.MinMinutes, ...
            'Recording no longer has enough clean REM.')
        EpochLength = Parameters.EpochLengths.(Dataset);
        Metadata.AvailableCleanREMMinutes = CleanREMMinutes;
        Metadata.RetainedREMMinutes = numel(OriginalEpochs)*EpochLength/60;
        Metadata.EnoughCleanREM = true;
        CustomBands = oscip.utils.bandtable2struct(Metadata, Parameters.Bands, ...
            {Parameters.CustomBands.ScoringLabel}, []);
        [REMEEG, Cleaning] = sourceLocCleanREM(EEG, Artefacts, OriginalEpochs, Dataset, Parameters);
        OriginalSamples = [(OriginalEpochs(:)-1)*round(EpochLength*REMEEG.srate)+1, ...
            OriginalEpochs(:)*round(EpochLength*REMEEG.srate)];
        ProcessingLabel = Parameters.ProcessingLabel;
        save(DestinationFile, 'REMEEG', 'Metadata', 'CustomBands', 'OriginalEpochs', ...
            'OriginalSamples', 'Cleaning', 'MontageChanlocs', 'RemovedChannels', ...
            'EpochLength', 'Parameters', ...
            'ProcessingLabel', 'EEGFile', 'ArtefactFile', '-v7.3')
        disp(['Finished ', Filename])
    catch RecordingError
        warning('SourceLoc:PreparationFailed', '%s', RecordingError.message)
    end
end
