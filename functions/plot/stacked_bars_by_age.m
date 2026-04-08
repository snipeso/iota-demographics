function stacked_bars_by_age(MetadataUnique, ClassColumn, ColorString, PlotProps)

% AgeBins = quantile(MetadataUnique.Age, 0:.2:1);
AgeBins = [0 12 20 30 55 70.1];
MetadataUnique.AgeBins = categorical(discretize(MetadataUnique.Age, AgeBins));

[counts, classNames, categoryNames] = crosstab(MetadataUnique.AgeBins, MetadataUnique.IotaClass);
rowTotals = sum(counts, 2);          % total people per class
propCounts = counts ./ rowTotals;
% propCounts = counts;

Colors = flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)], '', ColorString));

% XLabels =  string(round(AgeBins(1:end-1)+diff(AgeBins)));
AgeBins = round(AgeBins(:));
XLabels =  compose('%g–%g', AgeBins(1:end-1), AgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], Parameters.IotaBinLabels, PlotProps, Colors)
xtickangle(90)
xlabel('Age (y)')
ylim([0 100])
ylabel('%')
yticks(100*[.1  .3 .5 .7 .9])