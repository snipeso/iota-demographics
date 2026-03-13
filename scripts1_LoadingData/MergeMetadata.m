% crude script to merge the KISPI and NIN metadata tables
clear
clc
close all

KISPI = readtable("datatemp/Metadata_Children_Sleep.csv");
NIN = readtable("datatemp/selectedRecords.csv");

KISPI.ParticipantUnique = KISPI.Participant;
KISPI = movevars(KISPI, "ParticipantUnique", "After", "Participant");
KISPI.Lab = repmat({'KISPI'}, height(KISPI), 1);

NIN = NIN(:, {'sub', 'sub_unique', 'ses', 'PARTICIPANTS_age', 'PARTICIPANTS_sex', 'PARTICIPANTS_handedness'});
NIN.Properties.VariableNames = {'Participant', 'ParticipantUnique', 'Session', 'Age', 'Sex', 'Handedness'};

NIN.Dataset = cellstr(extractBefore(string(NIN.Participant), digitsPattern));
NIN.Lab = repmat({'NIN'}, height(NIN), 1);
NIN.Group = repmat({''}, height(NIN), 1);
NIN.Subgroup = nan(height(NIN), 1);
NIN.Condition = repmat({''}, height(NIN), 1);
NIN = movevars(NIN, {'Dataset', 'Lab'}, 'Before', 'Participant');

KISPI = movevars(KISPI, 'Lab', 'After', 'Dataset');
NIN = NIN(:, KISPI.Properties.VariableNames);

Metadata = [KISPI; NIN];
writetable(Metadata, "datatemp/Metadata_Merged.csv");
