function Metadata = fix_nin_sessions(Metadata)

Repeats = find(contains(Metadata.ParticipantUnique, '_'));

RepeatCore = extractBefore(Metadata.ParticipantUnique(Repeats), '_');

Metadata.ParticipantOriginal = Metadata.Participant;
Metadata.SessionOriginal = Metadata.Session;
RepeatCoreUnique = unique(RepeatCore);

for UniqueIdx = 1:numel(RepeatCoreUnique)
    Core = RepeatCoreUnique{UniqueIdx};
    RowIndexes = contains(Metadata.ParticipantUnique, Core);

    MetadataSubset = sortrows(Metadata(RowIndexes, :), {'Age', 'Session'}, 'ascend');
    SessionOrderHack = MetadataSubset.Age*10000 + MetadataSubset.RecordingIndex; % relies on age to sort in time; NB; this only works with the S1 vs S2 analyses because the repeated sessions are always when participants were younger
    [~, ~, MetadataSubset.Session] = unique(SessionOrderHack);
    MetadataSubset.Participant = repmat({Core}, nnz(RowIndexes), 1);
    Metadata(RowIndexes, :) = MetadataSubset;
end

