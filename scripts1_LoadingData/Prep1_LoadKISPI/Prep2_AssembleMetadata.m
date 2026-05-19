% gathers all the CSVs of the different datasets, and formats the
% information all nicely together.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters


Parameters = kispiPrepParameters();
Paths = Parameters.Paths;
MetadataPath = Paths.Metadata;
Datasets = Parameters.Datasets.KISPI;

DestinationFilename = 'Metadata_Children_Sleep.csv';

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

% get csv that converts original KISPI labels to new participant codes
ParticipantCodes = readtable(fullfile(MetadataPath, "ParticipantCodesSleep.csv"));

Metadata = table();
for Dataset = Datasets

    % load in tables of original datasets
    ParticipantInfo = readtable(fullfile(MetadataPath, ['Participants_', Dataset{1}, '.csv']));
    SessionInfo = readtable(fullfile(MetadataPath, ['Data_', Dataset{1}, '.csv']));

    ParticipantTableColumnNames = ParticipantInfo.Properties.VariableNames;

    for SessionIdx = 1:size(SessionInfo, 1)

        % gather basic metadata
        Row = table();
        Row.Dataset = Dataset;
        OldName = SessionInfo.Participant(SessionIdx);
        NewName = ParticipantCodes.NewName(strcmp(ParticipantCodes.OldName, OldName));

        if isempty(NewName)
            warning(['Participant name mistake ', OldName{1}, ' Dataset ', Dataset{1}])
            continue
        end

        Row.Participant = NewName;

        Session_Folder = switch_sleeplearning_session(Dataset, SessionInfo.Session{SessionIdx});
        Row.Session = Session_Folder;



        ParticipantInfoIdx = strcmp(ParticipantInfo.Participant, OldName);
        if nnz(ParticipantInfoIdx) ~= 1
            error(['Participant info error ', OldName, ' Dataset ', Dataset{1}])
        end

        Row.Sex = ParticipantInfo.Sex(ParticipantInfoIdx);
        Row.Handedness = lower(ParticipantInfo.Handedness(ParticipantInfoIdx));

        if ~iscell(Row.Handedness) && isnan(Row.Handedness)
            Row.Handedness = {''};
        end

        % calculate age, otherwise use provided age
        Birthday = ParticipantInfo.Birthday(ParticipantInfoIdx);
        ExperimentDate = SessionInfo.Date(SessionIdx);

        if contains('Age', ParticipantTableColumnNames)
            Row.Age = ParticipantInfo.Age(ParticipantInfoIdx); % for Synhom and EmoReact, I only have the already calculated ages
        else
            Row.Age = years(ExperimentDate-Birthday);
        end

        Row.Group = ParticipantInfo.Group(ParticipantInfoIdx);

        Subgroup = ParticipantInfo.SubGroup(ParticipantInfoIdx);

        if ~isnumeric(Subgroup) % little hack to turn a string into a unique number
            Subgroup = sum(ParticipantInfo.SubGroup{ParticipantInfoIdx}+0);
        end

        Row.Subgroup = Subgroup;


        Row.Condition = SessionInfo.Condition(SessionIdx);

        Metadata = cat(1, Metadata, Row);
    end
    disp(['Finished ', Dataset{1}])
end

writetable(Metadata, fullfile(MetadataPath, DestinationFilename));