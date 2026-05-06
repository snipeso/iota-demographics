function [MetadataLongi, LongiParticipants] = select_longitudinal_data(Metadata)
% only include data where there's more than one recording and that person
% has more than one age
LongiParticipants = unique(Metadata.Participant(Metadata.Session > 2));

RM = false(1, numel(LongiParticipants));
for ParticipantIdx= 1:numel(LongiParticipants)
    Indexes = ismember(Metadata.Participant, LongiParticipants{ParticipantIdx});

    AgeSpread = max(Metadata.Age(Indexes)) - min(Metadata.Age(Indexes));

    if AgeSpread < 1 || nnz(Indexes) < 2
        RM(ParticipantIdx) = true;
    end

end
LongiParticipants(RM) = [];
MetadataLongi = Metadata(ismember(Metadata.Participant, LongiParticipants), :);

MetadataLongi = sortrows(MetadataLongi, { 'Participant', 'Session'});