% Select ten eligible participants and save the last 20-30 clean REM minutes.
clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

ProjectDir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(ProjectDir, 'functions', 'gpt'))
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Destination = check_folder(Paths.CleanREM);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Selection

load(Paths.Metadata, 'Metadata')
KeepRecordings = strcmp(string(Metadata.Lab), Parameters.Selection.Lab) & ...
    Metadata.Age >= Parameters.Selection.AgeRange(1) & ...
    Metadata.Age <= Parameters.Selection.AgeRange(2) & ...
    Metadata.R_PeakAmplitude_Iota > Parameters.Selection.MinIotaAmplitude & ...
    isfinite(Metadata.R_PeakAmplitude_Iota);
Candidates = Metadata(KeepRecordings, :);
Candidates = sortrows(Candidates, {'R_PeakAmplitude_Iota', 'Participant', 'Session'}, ...
    {'descend', 'ascend', 'ascend'});
Candidates.AvailableCleanREMMinutes = nan(height(Candidates), 1);
Candidates.RetainedREMMinutes = nan(height(Candidates), 1);
Candidates.EnoughCleanREM = false(height(Candidates), 1);
Candidates.Selected = false(height(Candidates), 1);
Candidates.SelectionRank = nan(height(Candidates), 1);
Candidates.Status = repmat("Not assessed", height(Candidates), 1);
SelectedParticipants = strings(0, 1);
SelectionID = char(java.util.UUID.randomUUID);
SelectedMetadata = Candidates([], :);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:height(Candidates)
    if numel(SelectedParticipants) >= Parameters.Selection.MaxParticipants
        break
    end
    Participant = string(Candidates.Participant(RecordingIdx));
    if ismember(Participant, SelectedParticipants)
        Candidates.Status(RecordingIdx) = "Participant already selected";
        continue
    end
    try
        [EEGFile, Dataset] = filepath_from_metadata(Paths.UncleanEEG, Candidates, RecordingIdx);
        ArtefactFile = filepath_from_metadata(Paths.Artefacts, Candidates, RecordingIdx);
        Input = load(EEGFile, 'EEG', 'Scoring');
        [EEG, Artefacts, OriginalEpochs, Info] = sourceLocREMSelection( ...
            Input.EEG, Input.Scoring, ArtefactFile, Dataset, Parameters);
        Candidates.AvailableCleanREMMinutes(RecordingIdx) = Info.AvailableCleanREMMinutes;
        Candidates.RetainedREMMinutes(RecordingIdx) = Info.RetainedREMMinutes;
        Candidates.EnoughCleanREM(RecordingIdx) = Info.EnoughCleanREM;
        if ~Info.EnoughCleanREM
            Candidates.Status(RecordingIdx) = "Insufficient clean REM";
            save(fullfile(Destination, 'Eligibility.mat'), 'Candidates', 'Parameters')
            continue
        end

        [~, Filename] = fileparts(EEGFile);
        Filename = [Filename, '_', Parameters.ProcessingLabel, '.mat'];
        DestinationFile = fullfile(Destination, Filename);
        Metadata = Candidates(RecordingIdx, :);
        Metadata.Selected = true;
        Metadata.Status = "Saved";
        Metadata.SelectionRank = numel(SelectedParticipants)+1;
        CustomBands = oscip.utils.bandtable2struct(Metadata, Parameters.Bands, {'R'}, []);
        ReuseCleanFile = false;
        InputStamp = [dir(EEGFile); dir(ArtefactFile)];
        InputStamp = [[InputStamp.bytes]' [InputStamp.datenum]'];
        if exist(DestinationFile, 'file') && ~Parameters.Refresh
            Saved = load(DestinationFile, 'Parameters', 'OriginalEpochs', 'InputStamp');
            ReuseCleanFile = isfield(Saved, 'InputStamp') && ...
                isequal(Saved.InputStamp, InputStamp) && ...
                isequal(Saved.OriginalEpochs, OriginalEpochs) && ...
                isequal(Saved.Parameters.REM, Parameters.REM) && ...
                isequal(Saved.Parameters.ICA, Parameters.ICA) && ...
                Saved.Parameters.RunICA == Parameters.RunICA;
        end
        if ReuseCleanFile
            Saved = load(DestinationFile, 'REMEEG', 'Cleaning');
            REMEEG = Saved.REMEEG;
            Cleaning = Saved.Cleaning;
        else
            [REMEEG, Cleaning] = sourceLocCleanREM(EEG, Artefacts, OriginalEpochs, Dataset, Parameters);
        end
        OriginalSamples = [(OriginalEpochs(:)-1)*round(Info.EpochLength*REMEEG.srate)+1, ...
            OriginalEpochs(:)*round(Info.EpochLength*REMEEG.srate)];
        ProcessingLabel = Parameters.ProcessingLabel;
        save(DestinationFile, 'REMEEG', 'Metadata', 'CustomBands', 'OriginalEpochs', ...
            'OriginalSamples', 'Cleaning', 'Info', 'Parameters', 'SelectionID', ...
            'ProcessingLabel', 'EEGFile', 'ArtefactFile', 'InputStamp', '-v7.3')
        Candidates.Selected(RecordingIdx) = true;
        Candidates.SelectionRank(RecordingIdx) = numel(SelectedParticipants)+1;
        Candidates.Status(RecordingIdx) = "Saved";
        SelectedParticipants(end+1, 1) = Participant;
        SelectedMetadata = Candidates(Candidates.Selected, :);
        save(fullfile(Destination, 'Selection.mat'), 'SelectedMetadata', 'SelectionID', 'Parameters')
        disp(['Finished ', Filename])
    catch RecordingError
        Candidates.Status(RecordingIdx) = string(RecordingError.message);
        warning('SourceLoc:PreparationFailed', '%s', RecordingError.message)
    end
    save(fullfile(Destination, 'Eligibility.mat'), 'Candidates', 'Parameters')
end

save(fullfile(Destination, 'Selection.mat'), 'SelectedMetadata', 'SelectionID', 'Parameters')
save(fullfile(Destination, 'Eligibility.mat'), 'Candidates', 'Parameters')
disp(['Saved ', num2str(height(SelectedMetadata)), ' eligible participants'])
