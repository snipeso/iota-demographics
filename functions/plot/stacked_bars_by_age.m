function stacked_bars_by_age(MetadataUnique, ClassColumn, ClassLabels, ColorString, PlotProps, AgeBins)
arguments
    MetadataUnique table
    ClassColumn {mustBeTextScalar}
    ClassLabels = []
    ColorString {mustBeTextScalar} = 'green'
    PlotProps = []
    AgeBins (1,:) double = [0 12 20 30 55 70.1]
end

if ~ismember('Age', MetadataUnique.Properties.VariableNames)
    error('stacked_bars_by_age:MissingAgeColumn', ...
        'MetadataUnique must contain an Age column.')
end

if ~ismember(ClassColumn, MetadataUnique.Properties.VariableNames)
    error('stacked_bars_by_age:MissingClassColumn', ...
        'MetadataUnique must contain the class column "%s".', ClassColumn)
end

AgeGroups = categorical(discretize(MetadataUnique.Age, AgeBins));
ClassData = MetadataUnique.(ClassColumn);

[counts, ~, categoryNames] = crosstab(AgeGroups, ClassData);
rowTotals = sum(counts, 2);
propCounts = counts ./ rowTotals;

if isempty(ClassLabels)
    ClassLabels = categoryNames;
elseif numel(ClassLabels) ~= size(counts, 2)
    error('stacked_bars_by_age:ClassLabelMismatch', ...
        'ClassLabels must have one label per class returned by crosstab.')
end

Colors = flip(chART.color_picker([1, numel(ClassLabels)], '', ColorString));

RoundedAgeBins = round(AgeBins(:));
XLabels = compose('%g–%g', RoundedAgeBins(1:end-1), RoundedAgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], ClassLabels, PlotProps, Colors)
xtickangle(90)
xlabel('Age (y)')
ylim([0 100])
ylabel('%')
yticks(100*[.1 .3 .5 .7 .9])
