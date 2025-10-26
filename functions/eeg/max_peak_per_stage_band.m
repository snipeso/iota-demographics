function PeaksMatrix = max_peak_per_stage_band(PeaksTable, Bands, ScoringIndexes)

nStages = numel(ScoringIndexes);
BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);

PeaksMatrix = nan(nStages, nBands, 4);

for StageIdx = 1:nStages

    for BandIdx  =1:nBands
        Band = Bands.(BandLabels{BandIdx});
        SubTable = PeaksTable(PeaksTable.Stage==ScoringIndexes(StageIdx) & PeaksTable.Frequency>=Band(1) & PeaksTable.Frequency<Band(2), :);
        [~, Idx] = max(SubTable.Amplitude);
        if isempty(Idx)
            continue
        end
        PeaksMatrix(StageIdx, BandIdx, 1) = SubTable.Frequency(Idx);
        PeaksMatrix(StageIdx, BandIdx, 2) = SubTable.Amplitude(Idx);
        PeaksMatrix(StageIdx, BandIdx, 3) = SubTable.Bandwidth(Idx);
        PeaksMatrix(StageIdx, BandIdx, 4) = SubTable.Prominance(Idx);
    end
end