clear
clc
close all

Parameters = kispiPrepParameters();
Paths = Parameters.Paths;
MetadataPath = Paths.Metadata;
Datasets = Parameters.Datasets.KISPI;

ParticipantCodes = readtable(fullfile(MetadataPath, "ParticipantCodesSleep.csv"));

Metadata = table();
for Dataset = Datasets

    ParticipantInfo = readtable(fullfile(MetadataPath, ['Participants_', Dataset{1}, '.csv']));
    SessionInfo = readtable(fullfile(MetadataPath, ['Data_', Dataset{1}, '.csv']));

    ParticipantTableColumnNames = ParticipantInfo.Properties.VariableNames;

    for SessionIdx = 1:size(SessionInfo, 1)
        Row = table();
        Row.Dataset = Dataset;
        OldName = SessionInfo.Participant(SessionIdx);
        NewName = ParticipantCodes.NewName(strcmp(ParticipantCodes.OldName, OldName));
        if isempty(NewName)
            warning(['Participant name mistake ', OldName{1}, ' Dataset ', Dataset{1}])
            continue
        end
        Row.Participant = NewName;
        Row.Session = SessionInfo.Session(SessionIdx);
        
        ParticipantInfoIdx = strcmp(ParticipantInfo.Participant, OldName);
        if nnz(ParticipantInfoIdx) ~= 1
            error(['Participant info error ', OldName, ' Dataset ', Dataset{1}])
        end
        Row.Sex = ParticipantInfo.Sex(ParticipantInfoIdx);
        Row.Handedness = lower(ParticipantInfo.Handedness(ParticipantInfoIdx));

        if ~iscell(Row.Handedness) && isnan(Row.Handedness)
            Row.Handedness = {''};
        end

        Birthday = ParticipantInfo.Birthday(ParticipantInfoIdx);
        ExperimentDate = SessionInfo.Date(SessionIdx);

        if contains(ParticipantTableColumnNames, 'Age')
            Row.Age = ParticipantInfo.Age; % for Synhom and EmoReact, I only have the already calculated ages
        else
            Row.Age = years(ExperimentDate-Birthday);
        end

        Row.Group = ParticipantInfo.Group(ParticipantInfoIdx);
        Row.Subgroup = ParticipantInfo.SubGroup(ParticipantInfoIdx);
                        Row.Condition = SessionInfo.Condition(SessionIdx);
        
        Metadata = cat(1, Metadata, Row);
    end
end

writetable(Metadata, fullfile(MetadataPath, 'Metadata_Children_Sleep.csv'));