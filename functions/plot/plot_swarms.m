function plot_swarms(Table, CategoryColumn, DataColumn, Categories, Labels, Colors, PlotProps)
% One swarmchart per category at x = 1..numel(Categories), each in its own
% color, with a horizontal line at the category median.
arguments
    Table table
    CategoryColumn {mustBeTextScalar}
    DataColumn {mustBeTextScalar}
    Categories
    Labels
    Colors
    PlotProps = []
end

if iscell(Colors)
    ColorMat = vertcat(Colors{:});
else
    ColorMat = Colors;
end

nCats = numel(Categories);
hold on
for CatIdx = 1:nCats
    Rows = Table.(CategoryColumn) == Categories(CatIdx);
    Y = Table.(DataColumn)(Rows);
    Y = Y(~isnan(Y));
    if isempty(Y); continue; end
    X = repmat(CatIdx, numel(Y), 1);
    swarmchart(X, Y, 15, ColorMat(CatIdx, :), 'filled', 'MarkerFaceAlpha', .7)
    plot([CatIdx - .3, CatIdx + .3], repmat(median(Y), 1, 2), '-', ...
        'Color', ColorMat(CatIdx, :), 'LineWidth', 2)
end

xlim([.5, nCats + .5])
xticks(1:nCats)
xticklabels(Labels)
if ~isempty(PlotProps)
    chART.set_axis_properties(PlotProps)
end
box off
end
