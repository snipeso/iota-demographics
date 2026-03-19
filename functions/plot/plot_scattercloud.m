function plot_scattercloud(Table, XColumn, YColumn, PlotProps, ColorGroupColumn, PlotZeroLine, Colors, XLim, YLim)
arguments
    Table
    XColumn
    YColumn
    PlotProps = chART.load_plot_properties();
    ColorGroupColumn = '';
    PlotZeroLine = false;
    Colors = [];
    XLim = [min(Table.(XColumn)), max(Table.(XColumn))];
    YLim = [min(Table.(YColumn)), max(Table.(YColumn))];
end

if ~isempty(ColorGroupColumn)
    Groups = unique(Table.(ColorGroupColumn));
    nGroups = numel(Groups);
else
    ColorGroupColumn = 'DummyIndexes';
    Table.(ColorGroupColumn) = ones(size(Table, 1), 1);
    Groups = 1;
    nGroups = 1;
end

if isempty(Colors)
    Colors = flip(chART.color_picker(nGroups), 1);
end

hold on
if PlotZeroLine
    plot(XLim, [0 0], ':', 'Color', 'k', 'HandleVisibility','off')
end

for GroupIdx = 1:nGroups
    Indexes = ismember(Table.(ColorGroupColumn), Groups(GroupIdx));
    scatter(Table.(XColumn)(Indexes), Table.(YColumn)(Indexes), PlotProps.Scatter.Size, ...
        'MarkerFaceColor', chART.utils.pale_colors(Colors(GroupIdx,:), .75), ...
        'MarkerEdgeColor','none', ...
        'MarkerFaceAlpha', PlotProps.Scatter.Alpha)
    colormap(PlotProps.Color.Maps.Linear)
end
chART.set_axis_properties(PlotProps)

xlim(XLim)


[R, p] = corr(Table.(XColumn),  Table.(YColumn), 'Rows', 'complete');
AllR = nan(1, numel(Groups));
if p<.05 && nnz(Table.(XColumn)) > 1 && nnz(Table.(YColumn)) >1

    h = lsline;

    for GroupIdx = 1:numel(Groups)
        set(h(GroupIdx),'color', Colors(numel(Groups)+1-GroupIdx,:), 'LineWidth', PlotProps.Line.Width)
        [RGroup, p] = corr(Table.(XColumn)(ismember(Table.(ColorGroupColumn), Groups(GroupIdx))),  Table.(YColumn)(ismember(Table.(ColorGroupColumn), Groups(GroupIdx))), 'Rows', 'complete');
        % if p < .05
            AllR(GroupIdx) = RGroup;
        % end
    end
end

if R>0
    Start = XLim(1);
    HA = 'left';
else
    Start = XLim(2);
    HA = 'right';
end

if ~isempty(YLim) && YLim(1)~=YLim(2) && not(any(isnan(YLim)))
    ylim(YLim)
else
    YLim = ylim;
end

X = Table.(XColumn);
Y = Table.(YColumn);
Nans = isnan(X)| isnan(Y);
Y(Nans)= [];
X(Nans) = [];

if numel(X) > 5
    if nGroups > 1
        yTop = YLim(end);
        % dy   = 0.06 * range(YLim);
        % dy   = 0.08 * range(YLim);
        dy   = 0.1 * range(YLim);

        for GroupIdx = 1:nGroups
            Rstr = num2str(AllR(GroupIdx),'%.2f');
            Rstr = replace(Rstr,'0.','.');
            text(Start, yTop-(GroupIdx-1)*dy, ...
                ['R=', Rstr], ...
                'FontName', PlotProps.Text.FontName, ...
                'FontSize', PlotProps.Text.AxisSize, ...
                'HorizontalAlignment', HA, ...
                'Color', chART.utils.pale_colors(Colors(GroupIdx,:), .75))
        end
    else
        R = corr(X, Y, 'rows','complete');
        RhoString = num2str(R, '%.2f');
        RhoString = replace(RhoString, '0.', '.');
        text(Start, YLim(end), ['R=', RhoString], ...
            'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.AxisSize, 'HorizontalAlignment', HA)
    end
end

chART.utils.pad_axis('y', .05)
chART.utils.pad_axis('x', .05)


if nGroups>1
    legend(Groups)
end



