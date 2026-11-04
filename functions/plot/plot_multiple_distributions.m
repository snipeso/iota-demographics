function plot_multiple_distributions(DataCells, Labels, Colors, PlotProps, MinSwarmThreshold, MarkerSize)
% Draws one distribution per group at x = 1..N, with violins when every
% group has at least MinSwarmThreshold non-NaN points and the swarm style
% of plot_swarms.m otherwise. DataCells is a cell array of vectors (one per
% group); Labels and Colors must match it in length. MarkerSize controls
% the swarm marker size (ignored for the violin path).
arguments
    DataCells (1, :) cell
    Labels (1, :) cell
    Colors (:, 3) double
    PlotProps = []
    MinSwarmThreshold (1, 1) double = 100
    MarkerSize (1, 1) double = 5
end

nGroups = numel(DataCells);
GroupSizes = cellfun(@(y) nnz(~isnan(y(:))), DataCells);

if all(GroupSizes >= MinSwarmThreshold)
    draw_violins(DataCells, Colors)
else
    draw_swarms(DataCells, Colors, MarkerSize)
end

xlim([.5 nGroups + .5])
xticks(1:nGroups)
xticklabels(Labels)
if ~isempty(PlotProps)
    chART.set_axis_properties(PlotProps)
end
box off
end


function draw_violins(DataCells, Colors)
for CatIdx = 1:numel(DataCells)
    chART.external.violin(DataCells{CatIdx}, 'x', [CatIdx 0], ...
        'facecolor', Colors(CatIdx, :), 'edgecolor', 'none', ...
        'mc', [], 'medc', Colors(CatIdx, :), 'plotlegend', false);
end
end


function draw_swarms(DataCells, Colors, MarkerSize)
DarkColors = Colors * 0.6;
hold on
for CatIdx = 1:numel(DataCells)
    Y = DataCells{CatIdx};
    Y = Y(~isnan(Y));
    if isempty(Y); continue; end
    X = repmat(CatIdx, numel(Y), 1);
    swarmchart(X, Y, MarkerSize, Colors(CatIdx, :), 'filled', 'MarkerFaceAlpha', .5, 'XJitterWidth', .5);
    plot([CatIdx - .3, CatIdx + .3], repmat(median(Y), 1, 2), '-', ...
        'Color', DarkColors(CatIdx, :), 'LineWidth', 2);
end
end
