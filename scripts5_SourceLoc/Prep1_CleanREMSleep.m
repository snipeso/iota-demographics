% Select ten eligible participants and save the last clean minutes of the chosen stage.
clear
clc

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = false;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Destination = check_folder(Paths.CleanEEG);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Select recordings

load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata')
PeakAmplitude = Metadata.([Parameters.SleepStage '_PeakAmplitude_' Parameters.TargetBand]);
PeakBandwidth = Metadata.([Parameters.SleepStage '_PeakBandwidth_' Parameters.TargetBand]);
if strcmp(Parameters.SleepStage, 'R')
    StageMinutes = Metadata.TimeREM;
elseif strcmp(Parameters.SleepStage, 'W')
    % This is an upper bound: TIB also includes unscored epochs.
    % The cleaning loop checks the actual amount of clean scored wake.
    StageMinutes = Metadata.TIB - Metadata.TST;
else
    StageMinutes = Metadata.(['Time' Parameters.SleepStage]);
end
KeepRecordings = strcmp(string(Metadata.Lab), Parameters.Selection.Lab) & ...
    Metadata.Age >= Parameters.Selection.AgeRange(1) & ...
    Metadata.Age <= Parameters.Selection.AgeRange(2) & ...
    StageMinutes >= Parameters.Stage.MinMinutes & ...
    PeakAmplitude > Parameters.Selection.MinPeakAmplitude & ...
    PeakBandwidth < Parameters.Selection.MaxPeakBandwidth & ...
    isfinite(PeakBandwidth) & isfinite(PeakAmplitude);
% Mark the strongest eligible recording for each of the top ten participants.
EligibleIndexes = find(KeepRecordings);
[~, AmplitudeOrder] = sort(PeakAmplitude(EligibleIndexes), 'descend');
EligibleIndexes = EligibleIndexes(AmplitudeOrder);
[~, ParticipantIndexes] = unique(Metadata.Participant(EligibleIndexes), 'stable');
SelectedIndexes = EligibleIndexes(ParticipantIndexes);
SelectedIndexes = SelectedIndexes(1:min(numel(SelectedIndexes), Parameters.Selection.MaxParticipants));
Metadata.SourceLocSelected = zeros(height(Metadata), 1);
Metadata.SourceLocSelected(SelectedIndexes) = 1;
nRecordings = height(Metadata);
Metadata.AvailableCleanStageMinutes = nan(height(Metadata), 1);
Metadata.RetainedStageMinutes = nan(height(Metadata), 1);
Metadata.EnoughCleanStage = false(height(Metadata), 1);
Metadata.SourceLocSleepStage = repmat(string(Parameters.SleepStage), height(Metadata), 1);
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
    [StageEEG, OriginalEpochs, CleanStageMinutes, MontageChanlocs, RemovedChannels] = sourceLocStageSelection( ...
        EEG, Scoring, Artefacts, Chanlocs, Dataset, Parameters);
    clear EEG
    EpochLength = Parameters.EpochLengths.(Dataset);
    MetadataRow.AvailableCleanStageMinutes = CleanStageMinutes;
    MetadataRow.RetainedStageMinutes = numel(OriginalEpochs)*EpochLength/60;
    MetadataRow.EnoughCleanStage = MetadataRow.RetainedStageMinutes >= Parameters.Stage.MinMinutes;
    MetadataRow.EnoughChannels = StageEEG.nbchan >= Parameters.MinChannels;
    Metadata(RecordingIdx, :) = MetadataRow;
    if ~MetadataRow.EnoughCleanStage
        disp(['Not enough clean ', Parameters.SleepStage, ': ', EEGFile])
        continue
    end
    if ~MetadataRow.EnoughChannels
        disp(['Too few channels remain: ', EEGFile])
        continue
    end

    TargetBands = struct();
    TargetBands.(Parameters.TargetBand) = Parameters.TargetFrequencyRange;
    if Parameters.UseCustomBand
        CustomBands = oscip.utils.bandtable2struct(MetadataRow, TargetBands, ...
            {Parameters.SleepStage}, []);
    else
        CustomBands = TargetBands;
    end
    % Cut-only StageEEG stays unchanged for manual comparison with ICAEEG.
    StageEEG = eeg_checkset(StageEEG);
    if strcmp(Parameters.SleepStage, 'R')
        REMEEG = StageEEG; % Preserve the manual REM inspection variable.
    end
    [ICAEEG, Cleaning] = sourceLocCleanEEG(StageEEG, Dataset, Parameters);
    % Set a breakpoint here to inspect StageEEG and ICAEEG before saving.
    OriginalSamples = [(OriginalEpochs(:)-1)*round(EpochLength*StageEEG.srate)+1, ...
        OriginalEpochs(:)*round(EpochLength*StageEEG.srate)];
    ProcessingLabel = Parameters.ProcessingLabel;
    save(DestinationFile, 'StageEEG', 'ICAEEG', 'MetadataRow', 'CustomBands', 'OriginalEpochs', ...
        'OriginalSamples', 'Cleaning', 'MontageChanlocs', 'RemovedChannels', ...
        'EpochLength', 'Parameters', ...
        'ProcessingLabel', 'EEGFile', 'ArtefactFile', '-v7.3')
    disp(['Finished ', Filename])
end
