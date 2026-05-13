function plot_swarms(Table, CategoryColumn, DataColumn, Categories, Labels, Colors, PlotProps, StatsP, MarkerSize)
% One swarmchart per category at x = 1..numel(Categories), each in its own
% color, with a horizontal line at the category median (drawn darker via
% chART.utils.pale_colors with Prcnt>1 so it stands out against the swarm).
% If StatsP is provided, all-pairs unpaired t-tests are overlaid using
% chART.plot.paired_significance_stars.
arguments
    Table table
    CategoryColumn {mustBeTextScalar}
    DataColumn {mustBeTextScalar}
    Categories
    Labels
    Colors
    PlotProps = []
    StatsP = []
    MarkerSize (1, 1) double = 5
end

if iscell(Colors)
    ColorMat = vertcat(Colors{:});
else
    ColorMat = Colors;
end
DarkColors = ColorMat * 0.6;

nCats = numel(Categories);
DataCells = cell(1, nCats);

hold on
for CatIdx = 1:nCats
    Rows = Table.(CategoryColumn) == Categories(CatIdx);
    Y = Table.(DataColumn)(Rows);
    Y = Y(~isnan(Y));
    DataCells{CatIdx} = Y;
    if isempty(Y); continue; end
    X = repmat(CatIdx, numel(Y), 1);
    swarmchart(X, Y, MarkerSize, ColorMat(CatIdx, :), 'filled', 'MarkerFaceAlpha', .5, 'XJitterWidth', .5)
    plot([CatIdx - .3, CatIdx + .3], repmat(median(Y), 1, 2), '-', ...
        'Color', DarkColors(CatIdx, :), 'LineWidth', 2)
end

xlim([.5, nCats + .5])
xticks(1:nCats)
xticklabels(Labels)
if ~isempty(PlotProps)
    chART.set_axis_properties(PlotProps)
end
box off

if ~isempty(StatsP)
    PairStats = pairwise_unpaired_ttests(DataCells, StatsP);
    chART.plot.paired_significance_stars(PairStats, 1:nCats, [], DarkColors, PlotProps)
end
end
