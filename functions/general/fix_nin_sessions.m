function Metadata = fix_nin_sessions(Metadata)

Repeats = find(contains(Metadata.ParticipantUnique, '_'));

RepeatCore = extractBefore(Metadata.ParticipantUnique(Repeats), '_');


RepeatCoreUnique = unique(RepeatCore);

for UniqueIdx = 1:numel(RepeatCoreUnique)
    Core = RepeatCoreUnique{UniqueIdx};
    RowIndexes = contains(Metadata.ParticipantUnique, Core);

    MetadataSubset = sortrows(Metadata(RowIndexes, :), {'Age', 'Session'}, 'ascend');
    MetadataSubset.Session = (1:nnz(RowIndexes))';
    MetadataSubset.Participant = repmat({Core}, nnz(RowIndexes), 1);
    Metadata(RowIndexes, :) = MetadataSubset;
end

warning('Fixing sessions in NIN suboptimal, because it might assign session 2 to a session much later, but oh well, it didnt happen in practice')