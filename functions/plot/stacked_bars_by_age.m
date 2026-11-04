function stacked_bars_by_age(MetadataUnique, ClassData, ClassLabels, Colors, PlotProps, AgeBins)
% Plot the supplied categories by age, with one ClassData value per table row.
arguments
    MetadataUnique table
    ClassData
    ClassLabels = []
    Colors double = []
    PlotProps = []
    AgeBins (1,:) double = [0 12 20 30 55 70.1]
end

if ~ismember('Age', MetadataUnique.Properties.VariableNames)
    error('stacked_bars_by_age:MissingAgeColumn', ...
        'MetadataUnique must contain an Age column.')
end

if numel(ClassData) ~= height(MetadataUnique)
    error('stacked_bars_by_age:ClassSizeMismatch', ...
        'ClassData must contain one value per metadata row.')
end

ClassData = ClassData(:);

if isempty(ClassLabels)
    if isnumeric(ClassData)
        ClassLabels = cellstr(string(sort(unique(ClassData(~isnan(ClassData))))));
    elseif iscategorical(ClassData)
        ClassLabels = cellstr(string(categories(ClassData)));
    else
        ClassLabels = cellstr(string(unique(ClassData)));
    end
else
    ClassLabels = cellstr(string(ClassLabels));
end

if isempty(Colors)
    Colors = flip(chART.color_picker([1, numel(ClassLabels)], '', 'green'));
elseif size(Colors, 1) ~= numel(ClassLabels) || size(Colors, 2) ~= 3
    error('stacked_bars_by_age:ColorMismatch', ...
        'Colors must be nClasses x 3 and match the number of ClassLabels.')
end

propCounts = zeros(numel(AgeBins)-1, numel(ClassLabels));
AgeIdx = discretize(MetadataUnique.Age, AgeBins);

if isnumeric(ClassData)
    ClassIdx = ClassData;
elseif iscategorical(ClassData)
    CategoryValues = str2double(string(categories(ClassData)));
    if all(~isnan(CategoryValues))
        ClassIdx = nan(size(ClassData));
        Defined = ~isundefined(ClassData);
        ClassIdx(Defined) = CategoryValues(double(ClassData(Defined)));
    else
        [Found, ClassIdx] = ismember(cellstr(string(ClassData)), ClassLabels);
        ClassIdx = double(ClassIdx);
        ClassIdx(~Found) = nan;
    end
else
    [Found, ClassIdx] = ismember(cellstr(string(ClassData)), ClassLabels);
    ClassIdx = double(ClassIdx);
    ClassIdx(~Found) = nan;
end

ValidRows = ~isnan(AgeIdx) & ~isnan(ClassIdx);
ValidRows = ValidRows & ClassIdx >= 1 & ClassIdx <= numel(ClassLabels);

if any(~isnan(ClassIdx) & ~(ClassIdx >= 1 & ClassIdx <= numel(ClassLabels)))
    error('stacked_bars_by_age:ClassLabelMismatch', ...
        'Class labels do not align with the supplied class values.')
end

if any(ValidRows)
    counts = accumarray([AgeIdx(ValidRows), ClassIdx(ValidRows)], 1, ...
        [numel(AgeBins)-1, numel(ClassLabels)]);
    propCounts = counts;
    rowTotals = sum(propCounts, 2);
    NonZeroRows = rowTotals > 0;
    propCounts(NonZeroRows, :) = propCounts(NonZeroRows, :) ./ rowTotals(NonZeroRows);
end

RoundedAgeBins = round(AgeBins(:));
XLabels = compose('%g–%g', RoundedAgeBins(1:end-1), RoundedAgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], ClassLabels, PlotProps, Colors);
xtickangle(90)
xlabel('Age (y)');
ylim([0 100])
ylabel('%');
yticks(100*[.1 .3 .5 .7 .9])

disp(['Percentage outside the first category (', ClassLabels{1}, ') by age:'])
disp(strcat(string(XLabels), ": ", string(round(100*(1 - propCounts(:,1))))))
