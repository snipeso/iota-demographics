function Metadata = load_metadata(Path, Datasets)
% this makes sure that the same metadata structure gets loaded in each
% time, and the same changes are made to it across analysis scripts, and
% fixes all the little problems acumulated over time.


Metadata = readtable(Path);
Metadata = Metadata(contains(Metadata.Dataset, Datasets.All), :);

% this removes all the extra questions from the NIN dataset
Metadata = Metadata(:, 1:10);

Labs = fieldnames(Datasets);
Labs(contains(Labs, 'All')) = [];

for LabIdx = 1:numel(Labs)
    Indexes = ismember(Metadata.Dataset, Datasets.(Labs{LabIdx}));
    Metadata.Lab(Indexes) = repmat(Labs(LabIdx), nnz(Indexes), 1); % might not be necessary to write this way, but its safe
end

Metadata.RecordingIndex = transpose(1:size(Metadata,1)); % for ease of indexing
