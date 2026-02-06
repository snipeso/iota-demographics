function UniqueMetadata = unique_metadata(Metadata, Column, AverageSessions)
arguments
    Metadata
    Column = 'Participant';
    AverageSessions = false;
end

% from iota-demographics

OutcomeVariables = get_outcome_variables(Metadata);
[UniqueItems, UniqueIndx] = unique(Metadata.(Column));

try
    Nans = isnan(UniqueItems);
    UniqueItems(Nans) = [];
    UniqueIndx(Nans) = [];
end

UniqueMetadata = Metadata(UniqueIndx, :);


if AverageSessions && ~isempty(OutcomeVariables)
    for ItemIdx = 1:numel(UniqueItems)
        for Variable = OutcomeVariables
            UniqueMetadata.(Variable{1})(ItemIdx) = mean(Metadata.(Variable{1})(ismember(Metadata.(Column), UniqueItems(ItemIdx))), 'omitnan');
        end
    end
else
    disp('not averaging anything')
end