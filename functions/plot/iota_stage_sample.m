function [MatchHarmonics, UniqueMatched, HasStageData] = iota_stage_sample(MatchHarmonics, BandMetadata, ScoringLabels)
% Select the Figure 1 recordings and match their stage coverage by file.

SourceMetadata = MatchHarmonics;
[MatchHarmonics, UniqueMatched] = adjust_metadata(MatchHarmonics);
SelectedMetadata = SourceMetadata(UniqueMatched.RecordingIndex, :);
SelectedFiles = recording_files(SelectedMetadata);
BandFiles = recording_files(BandMetadata);
assert(numel(unique(BandFiles)) == numel(BandFiles), ...
    'The band metadata contains duplicate recording files.')
[Found, BandRows] = ismember(SelectedFiles, BandFiles);
assert(all(Found), 'Band metadata is missing for %d selected Figure 1 recordings.', nnz(~Found))

% A nonmissing theta-power estimate indicates usable data for that stage.
PowerColumns = strcat(ScoringLabels, '_Power_Theta');
HasStageData = ~isnan(BandMetadata{BandRows, PowerColumns});
end

function Files = recording_files(Metadata)
Files = arrayfun(@(Row) filepath_from_metadata('', Metadata, Row), (1:height(Metadata))', 'UniformOutput', false);
end
