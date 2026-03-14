% crude script to merge the KISPI and NIN metadata tables
clear
clc
close all
MetadataDestination = 'D:\Data\NIN_Processed\Metadata';
KISPI = readtable("D:\Data\NIN_Processed\Metadata\Metadata_Children_Sleep.csv");
NIN = readtable("D:\Data\NIN_Processed\Metadata\selectedRecords.csv");

KISPI.ParticipantUnique = KISPI.Participant;
KISPI = movevars(KISPI, "ParticipantUnique", "After", "Participant");
KISPI.Lab = repmat({'KISPI'}, height(KISPI), 1);
KISPI.Session = str2double(extractAfter(string(KISPI.Session), "Session_"));
KISPI.Condition(cellfun(@isempty, KISPI.Condition)) = {'base'};

NIN = NIN(:, {'sub', 'sub_unique', 'run', 'PARTICIPANTS_age', 'PARTICIPANTS_sex', 'PARTICIPANTS_handedness', 'PARTICIPANTS_diagnosis'});
NIN.Properties.VariableNames = {'Participant', 'ParticipantUnique', 'run', 'Age', 'Sex', 'Handedness', 'Group'};

NIN.Dataset = cellstr(extractBefore(string(NIN.Participant), digitsPattern));
NIN.Lab = repmat({'NIN'}, height(NIN), 1);
NIN.Session = NIN.run;
NIN.run = [];
NIN.Sex(strcmp(NIN.Sex, 'female')) = {'f'};
NIN.Sex(strcmp(NIN.Sex, 'male')) = {'m'};
NIN.Handedness(strcmp(NIN.Handedness, 'right')) = {'r'};
NIN.Handedness(strcmp(NIN.Handedness, 'left')) = {'l'};
NIN.Handedness(strcmp(NIN.Handedness, 'ambi')) = {'a'};
NIN.Group(strcmp(NIN.Group, 'control')) = {'HC'};
NIN.Subgroup = nan(height(NIN), 1);
NIN.Condition = repmat({'base'}, height(NIN), 1);
NIN = movevars(NIN, {'Dataset', 'Lab'}, 'Before', 'Participant');

KISPI = movevars(KISPI, 'Lab', 'After', 'Dataset');
NIN = NIN(:, KISPI.Properties.VariableNames);

Metadata = [KISPI; NIN];
writetable(Metadata, fullfile(MetadataDestination, "AllMetadata.csv"));
