% This script takes the sleep data with the kispi codes, finds the code
% from the already coded wake data, and saves the EEG along with the
% scoring and artefact rejection.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = kispiPrepParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets.KISPI;
Refresh = false;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


% load in metadata
MetadataPath = fullfile(Paths.Metadata, 'ParticipantCodesSleep.csv');
Codes = readtable(MetadataPath);

% Codes(~contains(Codes.Dataset, Datasets), :) = [];
Codes(~contains(Codes.Dataset, 'SleepLearning'), :) = [];


nParticipants = size(Codes, 1);

for ParticipantIdx = 1:nParticipants

    OldName = Codes.OldName{ParticipantIdx};

   

    NewName = Codes.NewName{ParticipantIdx};
    Dataset = Codes.Dataset{ParticipantIdx};
    disp(['Attempting ', OldName])

    if strcmp(Dataset, 'Synhom') % TODO: could just change the wrong name in the csvs. just a thought.
        OldName = ['0', OldName];
    end

    DestinationPath = fullfile(Paths.Preprocessed, 'Specparam', 'MAT', Dataset);
    check_folder(DestinationPath);

    SourceEEG = fullfile(Paths.RawEEG, Dataset);
    SourceEEGFilenames = list_filenames(SourceEEG);
    SourceScoring = fullfile(Paths.OriginalScoring, Dataset, OldName);
    Sessions = list_filenames(SourceScoring);

    for SessionIdx = 1:numel(Sessions)

        %%% load in scoring and artefacts (lightest, so goes first)
        Session_Folder = Sessions{SessionIdx};
        FilenameScoring = list_filenames(fullfile(SourceScoring, Session_Folder), '.mat');

        % skip if missing
        if isempty(FilenameScoring)
            % see if vis file is present
            FilenameScoring = list_filenames(fullfile(SourceScoring, Session_Folder), '.vis');

            if isempty(FilenameScoring)
                disp([fullfile(SourceScoring, Session_Folder) ' is empty'])
                continue

            end
        elseif size(FilenameScoring, 1)>1
            warning(['Too many files in ', SourceScoring])
            continue
        end

        %%% handle session names

        % session code to save in new file
        Session_Folder_New = switch_sleeplearning_session(Dataset, Session_Folder);
        Session_Clean = replace(Session_Folder_New, '_', ''); % remove underscores because they are later used to separate other info in name

        Session_Original = Parameters.OriginalSessionLabels.(Dataset).(Session_Folder);

        NewFilename = strjoin({NewName, Dataset, [Session_Clean, '.mat']}, '_');

        if ~Refresh  && exist(fullfile(DestinationPath, NewFilename), 'file')
            disp(['Already did ', NewFilename])
            continue
        end

        % load
        FilePathScoring = fullfile(SourceScoring, Session_Folder, FilenameScoring{1});
        [isComplete, Time, Scoring, Artefacts, Chanlocs] = load_kispi_scoring(FilePathScoring);

        if ~isComplete
            warning(['Missing scoring '  FilenameScoring{1}])
%             continue
        end

        EEGFilename = SourceEEGFilenames(contains(SourceEEGFilenames, OldName) & ...
            contains(SourceEEGFilenames, Session_Original));

        if isempty(EEGFilename)
            warning(['Missing EEG for ' FilenameScoring{1}, ' ' Session_Original])
            continue
        elseif size(EEGFilename, 1)>1
            warning(['Too many EEGs for ' FilenameScoring{1}])
            continue
        end

        load(fullfile(SourceEEG, EEGFilename), 'EEG')

        if isempty(EEG.data)
            warning(['Missing EEG for ' FilenameScoring{1}])
            continue
        end

        %%% save all together
        save(fullfile(DestinationPath, NewFilename), 'EEG', 'Time', 'Artefacts', 'Scoring', 'Chanlocs', '-v7.3')
        disp(['Finished ', NewFilename])
    end
end