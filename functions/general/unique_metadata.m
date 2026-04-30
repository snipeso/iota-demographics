function UniqueMetadata = unique_metadata(Metadata, Column, AverageSessions, PreferSession2)
arguments
    Metadata
    Column = 'Participant';
    AverageSessions = false;
    PreferSession2 = false;
end

% from iota-demographics
% NB this version of unique metadata offers the option to select the second night, to
% avoid first-night effects when possible.

OutcomeVariables = get_outcome_variables(Metadata);
[UniqueItems, UniqueIndx] = unique(Metadata.(Column));

if PreferSession2
    UniqueMetadata = Metadata(Metadata.Session==2, :);

    MissingParticipants = setdiff(UniqueItems, UniqueMetadata.(Column));
    UniqueMetadata = cat(1, UniqueMetadata, Metadata(ismember(Metadata.(Column), MissingParticipants) & Metadata.Session==1, :));
else

    try
        Nans = isnan(UniqueItems);
        UniqueItems(Nans) = [];
        UniqueIndx(Nans) = [];
    end

    UniqueMetadata = Metadata(UniqueIndx, :);
end

if AverageSessions && ~isempty(OutcomeVariables)
    for ItemIdx = 1:numel(UniqueItems)
        for Variable = OutcomeVariables

            if isnumeric(Metadata.(Variable{1}))
                UniqueMetadata.(Variable{1})(ItemIdx) = mean(Metadata.(Variable{1})(ismember(Metadata.(Column), UniqueItems(ItemIdx))), 'omitnan');
            end
        end
    end
else
    disp('not averaging anything')
end