function [Metadata1, Metadata2] = match_sessions(Metadata, AgeLimit)
arguments
    Metadata
    AgeLimit = 0.5
end

if ismember('Exists', Metadata.Properties.VariableNames)
    Metadata(~Metadata.Exists, :) = [];
end

Metadata = sortrows(Metadata, {'Participant', 'Session'});
Participants = unique(Metadata.Participant);

Metadata1 = Metadata([], :);
Metadata2 = Metadata([], :);

for ParticipantIdx = 1:numel(Participants)
    ParticipantRows = Metadata(ismember(Metadata.Participant, Participants(ParticipantIdx)), :);

    PairFound = false;
    for i = 1:height(ParticipantRows)-1
        for j = i+1:height(ParticipantRows)
            if abs(ParticipantRows.Age(i) - ParticipantRows.Age(j)) <= AgeLimit
                Metadata1 = [Metadata1; ParticipantRows(i, :)];
                Metadata2 = [Metadata2; ParticipantRows(j, :)];
                PairFound = true;
                break;
            end
        end
        if PairFound
            break;
        end
    end
end
