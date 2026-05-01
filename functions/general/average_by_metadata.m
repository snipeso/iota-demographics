function [MatrixAveraged, MetadataAveraged, UniqueItems] = average_by_metadata(Matrix, Metadata, Column)
arguments
    Matrix
    Metadata table
    Column {mustBeTextScalar}
end

if size(Matrix, 1) ~= height(Metadata)
    error('average_by_metadata:SizeMismatch', ...
        'Matrix dimension 1 must match the number of rows in Metadata.')
end

if ~ismember(char(Column), Metadata.Properties.VariableNames)
    error('average_by_metadata:MissingColumn', ...
        'Column "%s" was not found in Metadata.', char(Column))
end

Column = char(Column);
GroupingValues = Metadata.(Column);
[UniqueItems, ~, GroupIndexes] = unique(GroupingValues, 'stable');

ValidGroups = ~is_missing_group(UniqueItems);
UniqueItems = UniqueItems(ValidGroups);
ValidGroupIndexes = find(ValidGroups);
GroupMap = zeros(numel(ValidGroups), 1);
GroupMap(ValidGroupIndexes) = 1:numel(ValidGroupIndexes);
ValidRows = GroupMap(GroupIndexes) > 0;
GroupIndexes = GroupMap(GroupIndexes(ValidRows));

MatrixSize = size(Matrix);
MatrixSize(1) = numel(UniqueItems);
FlatMatrix = reshape(Matrix, size(Matrix, 1), []);
FlatMatrix = FlatMatrix(ValidRows, :);

nGroups = numel(UniqueItems);
nRows = size(FlatMatrix, 1);
if nGroups == 0 || nRows == 0
    MatrixAveraged = nan(MatrixSize);
    MetadataAveraged = Metadata([], :);
    return
end

GroupingMatrix = sparse(GroupIndexes, 1:nRows, 1, nGroups, nRows);

NonNanMask = ~isnan(FlatMatrix);
FlatMatrixNoNan = FlatMatrix;
FlatMatrixNoNan(~NonNanMask) = 0;

FlatMatrixAveraged = full(GroupingMatrix * FlatMatrixNoNan);
Counts = full(GroupingMatrix * double(NonNanMask));
FlatMatrixAveraged = FlatMatrixAveraged ./ Counts;
FlatMatrixAveraged(Counts == 0) = nan;

OriginalRowIndexes = find(ValidRows);
[SortedGroups, SortOrder] = sort(GroupIndexes);
SortedRowIndexes = OriginalRowIndexes(SortOrder);
GroupStarts = [1; find(diff(SortedGroups) ~= 0) + 1];
GroupEnds = [GroupStarts(2:end) - 1; numel(SortedGroups)];

MetadataAveraged = Metadata(SortedRowIndexes(GroupStarts), :);
for VariableIdx = 1:numel(Metadata.Properties.VariableNames)
    VariableName = Metadata.Properties.VariableNames{VariableIdx};
    VariableValues = Metadata.(VariableName);

    for GroupIdx = 1:nGroups
        GroupRows = SortedRowIndexes(GroupStarts(GroupIdx):GroupEnds(GroupIdx));
        MetadataAveraged.(VariableName)(GroupIdx) = average_metadata_value(VariableValues(GroupRows));
    end
end

MatrixAveraged = reshape(FlatMatrixAveraged, MatrixSize);
end


function Value = average_metadata_value(Values)
if isnumeric(Values)
    if all(isnan(Values))
        Value = Values(1);
    else
        Value = mean(Values, 'omitnan');
    end
elseif islogical(Values) || iscategorical(Values) || isstring(Values) || iscellstr(Values)
    Value = mode_value(Values);
elseif isdatetime(Values)
    Missing = ismissing(Values);
    if all(Missing)
        Value = Values(1);
    else
        Value = mean(Values(~Missing));
    end
elseif isduration(Values)
    Missing = isnan(Values);
    if all(Missing)
        Value = Values(1);
    else
        Value = mean(Values(~Missing));
    end
else
    Value = mode_value(Values);
end
end


function Value = mode_value(Values)
if iscategorical(Values) || isstring(Values)
    Missing = ismissing(Values);
    NonMissing = Values(~Missing);
elseif iscellstr(Values)
    Missing = cellfun(@isempty, Values);
    NonMissing = Values(~Missing);
elseif islogical(Values)
    Missing = false(size(Values));
    NonMissing = Values;
else
    try
        Missing = ismissing(Values);
    catch
        Missing = false(size(Values));
    end
    NonMissing = Values(~Missing);
end

if isempty(NonMissing)
    Value = Values(1);
    return
end

[UniqueValues, ~, Indexes] = unique(NonMissing, 'stable');
Counts = accumarray(Indexes, 1);
[~, MostCommonIdx] = max(Counts);
Value = UniqueValues(MostCommonIdx);
end


function Missing = is_missing_group(Values)
if isnumeric(Values)
    Missing = isnan(Values);
elseif iscategorical(Values) || isstring(Values)
    Missing = ismissing(Values);
elseif iscellstr(Values)
    Missing = cellfun(@isempty, Values);
else
    try
        Missing = ismissing(Values);
    catch
        Missing = false(size(Values));
    end
end
end
