function plot_scatterplot_band(Metadata, XColumn, YColumn, SizeColumn, ColorColumn, PlotProps, SizeEdges, CLim, NLabel)
% Scatter of YColumn vs XColumn, marker size split by SizeColumn into the
% bins given by SizeEdges, colored by ColorColumn. A linear correlation is
% fit and drawn per size bin (solid if p < .05, dashed otherwise) and the R
% value is annotated on the right edge and printed to the command window.
% NLabel describes rows: 'Np' (default), 'Nr', or an explicit unit (e.g. 'cycles').

arguments
    Metadata table
    XColumn (1, :) char
    YColumn (1, :) char
    SizeColumn (1, :) char
    ColorColumn (1, :) char
    PlotProps struct
    SizeEdges (1, :) double = [-inf, inf]
    CLim (1, :) double = []
    NLabel (1, :) char = 'Np'
end

X = Metadata.(XColumn);
Y = Metadata.(YColumn);
SizeData = Metadata.(SizeColumn);
Color = Metadata.(ColorColumn);

Classes = discretize(SizeData, SizeEdges);
nBins = numel(SizeEdges) - 1;
MarkerSizes = [3 10 40];
nMarkerSizes = numel(MarkerSizes);

SizeClass = ceil(nMarkerSizes * Classes / nBins);
SizeClass = min(max(SizeClass, 1), nMarkerSizes);
SizeClass(isnan(SizeClass)) = 1;

scatter(X, Y, MarkerSizes(SizeClass), Color, 'filled', 'MarkerFaceAlpha', PlotProps.Scatter.Alpha);
chART.set_axis_properties(PlotProps)

ValidY = Y(isfinite(Y));
if ~isempty(ValidY)
    YMin = min(ValidY);
    YMax = max(ValidY);
    if YMin == YMax
        YPadding = max(abs(YMin) * 0.05, eps);
        ylim([YMin - YPadding, YMax + YPadding])
    else
        ylim([YMin, YMax])
    end
end

if ~isempty(CLim)
    clim(CLim)
end
axis tight

hold on
XLim = xlim;
YLim = ylim;
LineWidths = linspace(0.5, 3, nBins);
LineColor = [.15 .15 .15];
XText = XLim(2) + 0.01 * range(XLim);

for BinIdx = 1:nBins
    Indexes = Classes == BinIdx;
    XGroup = X(Indexes);
    YGroup = Y(Indexes);

    Nans = isnan(XGroup) | isnan(YGroup);
    XGroup(Nans) = [];
    YGroup(Nans) = [];

    if numel(XGroup) < 30 || numel(unique(XGroup)) < 2 || numel(unique(YGroup)) < 2
        continue
    end

    NGroup = numel(XGroup);

    [RValue, PGroup] = corr(XGroup, YGroup, 'Rows', 'complete');
    Fit = polyfit(XGroup, YGroup, 1);
    XFit = XLim;
    YFit = polyval(Fit, XFit);

    if PGroup < .05
        LineStyle = '-';
    else
        LineStyle = '--';
    end

    plot(XFit, YFit, 'Color', LineColor, 'LineWidth', LineWidths(BinIdx), 'LineStyle', LineStyle);

    YText = min(max(YFit(end), YLim(1)), YLim(2));
    text(XText, YText, ['R=', r_string(RValue)], ...
        'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.AxisSize, ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', ...
        'Color', LineColor);

    fprintf('Size bin %d [%.3g, %.3g]: R = %s, p %s, %s = %d\n', ...
        BinIdx, SizeEdges(BinIdx), SizeEdges(BinIdx + 1), ...
        r_string(RValue), p_relation_string(PGroup), NLabel, NGroup)
end
end
