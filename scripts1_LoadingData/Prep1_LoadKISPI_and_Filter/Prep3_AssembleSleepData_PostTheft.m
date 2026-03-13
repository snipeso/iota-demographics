% This script takes the sleep data with the kispi codes, finds the code
% from the already coded wake data, and saves the EEG along with the
% scoring and artefact rejection. NOTE: this is done after the data theft,
% and so recovers the scoring from the Artefacts files previously analyzed.
% 

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = kispiPrepParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets.KISPI;
Datasets = {'Providence'};
Refresh = false;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run
 

% load in metadata
MetadataPath = fullfile(Paths.Metadata, 'ParticipantCodesSleep.csv');
Codes = readtable(MetadataPath);

Codes(~contains(Codes.Dataset, Datasets), :) = [];

load('StandardChanlocs128.mat', 'StandardChanlocs')

nParticipants = size(Codes, 1);

for ParticipantIdx = 1:nParticipants

    OldName = Codes.OldName{ParticipantIdx};  

    NewName = Codes.NewName{ParticipantIdx};
    Dataset = Codes.Dataset{ParticipantIdx};
    disp(['Attempting ', OldName])

    if strcmp(Dataset, 'Synhom') % TODO: could just change the wrong name in the csvs. just a thought.
        OldName = ['0', OldName];
    end
    
    EmergencyArtefactPath = fullfile(Paths.Artefacts, Dataset);
    DestinationPath = fullfile(Paths.Preprocessed, 'Specparam', 'MAT', Dataset);
    check_folder(DestinationPath);

    SourceEEG = fullfile(Paths.RawEEG, Dataset);
    SourceEEGFilenames = list_filenames(SourceEEG);
    % SourceScoring = fullfile(Paths.OriginalScoring, Dataset, OldName);
    % Sessions = list_filenames(SourceScoring);
    SessionsNew = fieldnames(Parameters.OriginalSessionLabels.(Dataset));

    for SessionIdx = 1:numel(SessionsNew)

        %%% load in scoring and artefacts (lightest, so goes first)
        Session_Folder_New = SessionsNew{SessionIdx};
        Session_Folder = Parameters.OriginalSessionLabels.(Dataset).(Session_Folder_New);
       
        %%% handle session names

        % session code to save in new file
        % Session_Folder_New = switch_sleeplearning_session(Dataset, Session_Folder);
        Session_Clean = replace(Session_Folder_New, '_', ''); % remove underscores because they are later used to separate other info in name

        NewFilename = strjoin({NewName, Dataset, [Session_Clean, '.mat']}, '_');

        if ~Refresh  && exist(fullfile(DestinationPath, NewFilename), 'file')
            disp(['Already did ', NewFilename])
            continue
        end

        % load
        FilePathScoring = fullfile(EmergencyArtefactPath, NewFilename);
        if ~exist(FilePathScoring, 'file')
            warning(['Couldnt find artefacts / scoring for ' NewFilename])
            continue
        end
        load(FilePathScoring, 'Scoring', 'Time', 'ScoringIndexes', 'ScoringLabels', 'EpochLength')
        % [isComplete, Time, Scoring, Artefacts, Chanlocs] = load_kispi_scoring(FilePathScoring);
        
        
        Chanlocs = StandardChanlocs;
        Artefacts = false(numel(Chanlocs), numel(Scoring));


        EEGFilename = SourceEEGFilenames(contains(SourceEEGFilenames, OldName) & ...
            contains(SourceEEGFilenames, Session_Folder));

        if isempty(EEGFilename)
            warning(['Missing EEG for ' NewFilename, ' ' Session_Folder])
            continue
        elseif size(EEGFilename, 1)>1
            warning(['Too many EEGs for ' NewFilename])
            continue
        end

        load(fullfile(SourceEEG, EEGFilename), 'EEG')

        if isempty(EEG.data)
            warning(['Missing EEG for ' NewFilename])
            continue
        end

        
          % fix very stupid channel indexing mistake
                if strcmp(Datasets, 'Providence')
                    NewData = [EEG.data(1:64, :); EEG.data(97:128, :); EEG.data(65:96, :)];
                    EEG.data = NewData;
                end

        %%% save all together
        save(fullfile(DestinationPath, NewFilename), 'EEG', 'Time', 'Artefacts', 'Scoring', 'Chanlocs', '-v7.3')
        disp(['Finished ', NewFilename])
    end
end