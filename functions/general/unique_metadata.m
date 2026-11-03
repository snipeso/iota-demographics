function MetadataUnique = unique_metadata(Metadata, Column, AverageSessions, MaxColumn)
arguments
    Metadata
    Column = 'Participant';
    AverageSessions = false;
    MaxColumn = 'TimeREM';
end

% from iota-demographics
% Returns one row per unique value in Column. If the table has an 'Exists'
% column, rows where Exists is false are removed first. If MaxColumn is a
% non-empty column name, picks the row with the maximum value of MaxColumn
% per unique Column value (strict max; participants with all-NaN are dropped).
% If MaxColumn is an empty string, falls back to the first session.

if ismember('Exists', Metadata.Properties.VariableNames)
    Metadata(~Metadata.Exists, :) = [];
end

OutcomeVariables = get_outcome_variables(Metadata);
UniqueItems = unique(Metadata.(Column));

try
    Nans = isnan(UniqueItems);
    UniqueItems(Nans) = [];
end

if isempty(MaxColumn)
    [~, UniqueIndx] = unique(Metadata.(Column), 'first');
    try
        Nans = isnan(Metadata.(Column)(UniqueIndx));
        UniqueIndx(Nans) = [];
    end
    MetadataUnique = Metadata(UniqueIndx, :);
else
    KeepRows = false(height(Metadata), 1);
    for ItemIdx = 1:numel(UniqueItems)
        RowMask = ismember(Metadata.(Column), UniqueItems(ItemIdx));
        Values = Metadata.(MaxColumn);
        Values(~RowMask) = NaN;
        [MaxVal, MaxIdx] = max(Values);
        if ~isnan(MaxVal)
            KeepRows(MaxIdx) = true;
        end
    end
    MetadataUnique = Metadata(KeepRows, :);
end

if AverageSessions && ~isempty(OutcomeVariables)
    for ItemIdx = 1:numel(UniqueItems)
        for Variable = OutcomeVariables

            if isnumeric(Metadata.(Variable{1}))
                MetadataUnique.(Variable{1})(ItemIdx) = mean(Metadata.(Variable{1})(ismember(Metadata.(Column), UniqueItems(ItemIdx))), 'omitnan');
            end
        end
    end
else
    disp('not averaging anything')
end
