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
Datasets = Parameters.Datasets;
Refresh = false;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


% load in metadata
MetadataPath = fullfile(Paths.Metadata, 'ParticipantCodesSleep.csv');
Codes = readtable(MetadataPath);

Codes(~contains(Codes.Dataset, Datasets), :) = [];

nParticipants = size(Codes, 1);

for ParticipantIdx = 1:nParticipants
    OldName = Codes.OldName{ParticipantIdx};
    NewName = Codes.NewName{ParticipantIdx};
    Dataset = Codes.Dataset{ParticipantIdx};

    DestinationPath = fullfile(Paths.Preprocessed, 'Specparam', 'MAT', Dataset);
    check_folder(DestinationPath)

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
        Session_Clean = replace(Session_Folder, '_', ''); % remove underscores because they are later used to separate other info in name

        if strcmp(Dataset, 'SleepLearning')
            switch Session_Clean
                case 'Session11'
                    Session_Clean = 'Session1';
                case 'Session12'
                    Session_Clean = 'Session2';
                case 'Session2'
                    Session_Clean = 'Session3';
                case 'Session3'
                    Session_Clean = 'Session4';
                otherwise
                    error('something is wrong with the sessions')
            end

        end

        % session code in the EEG file name
        switch Dataset
            case {'ADHD', 'Providence'}
                Session_Original = ''; % they only had one session each
            case {'BMS', 'BMSSL', 'BMSAdults', 'Rebound', 'BMSSLmemo', 'Synhom'}
                Session_Original = lower(Session_Clean);
                %                 OldName = [OldName, '_']; % little trick to make sure it gets the right file (I think, it's been a while)
            case 'SleepLearning'
                if strcmp(Session_Folder, 'Session_1_1')
                    Session_Original = 'Session1';
                elseif  strcmp(Session_Folder, 'Session_1_2')
                    Session_Original = 'Session2';
                elseif strcmp(Session_Folder, 'Session_3')
                    Session_Original = 'FU2_';
                elseif strcmp(Session_Folder, 'Session_2')
                    Session_Original = 'FU_';
                end
            case 'EPISL'
                Session_Original = ['W', extractAfter(Session_Folder, '_')];
            case 'EmoReact'
                if strcmp(Session_Folder, 'Session_1')
                    SessionOriginal = 'adapt';
                else
                    SessionOriginal = 'exp';
                end
            otherwise
                error('incorrect dataset')
        end

        NewFilename = strjoin({NewName, Dataset, [Session_Clean, '.mat']}, '_');

        if ~Refresh  && exist(fullfile(DestinationPath, NewFilename), 'file')
            continue
        end

        % load
        FilePathScoring = fullfile(SourceScoring, Session_Folder, FilenameScoring{1});
        [isComplete, Time, Scoring, Artefacts, Chanlocs] = load_kispi_scoring(FilePathScoring);

        if ~isComplete
            continue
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