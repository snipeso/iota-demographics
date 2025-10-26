function [Metadata1, Metadata2] = match_sessions(Metadata, Session1, Session2)

ParticipantsWithTwoSessions = intersect(Metadata.Participant(ismember(Metadata.Session, Session1)), Metadata.Participant(ismember(Metadata.Session, Session2))); 
Metadata = Metadata(ismember(Metadata.Participant, ParticipantsWithTwoSessions), :);

Metadata = sortrows(Metadata, 'Participant');


Metadata1 = Metadata(ismember(Metadata.Session, Session1), :);
Metadata1 = unique_metadata(Metadata1);

Metadata2 = Metadata(ismember(Metadata.Session, Session2), :);
Metadata2 = unique_metadata(Metadata2);

