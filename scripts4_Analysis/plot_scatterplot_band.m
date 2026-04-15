function plot_scatterplot_band(Metadata, YColumn, PlotProps, AmplitudeEdges, CLim)
if nargin < 4 || isempty(AmplitudeEdges)
    AmplitudeEdges = [-inf, inf];
end
if nargin < 5
    CLim = [];
end

Y = Metadata.(YColumn);
AmpColumn = replace_peak_measure(YColumn, 'PeakAmplitude');
ColorColumn = replace_peak_measure(YColumn, 'PeakFrequency');

Amp = Metadata.(AmpColumn);
Classes = discretize(Amp, AmplitudeEdges);
nBins = numel(AmplitudeEdges) - 1;
SizeClass = ceil(3 * Classes / nBins);
SizeClass(isnan(SizeClass)) = 1;
MarkerSizes = [3 10 40];

Color = Metadata.(ColorColumn);
scatter(Metadata.Age, Y, MarkerSizes(SizeClass), ...
    Color, 'filled', 'MarkerFaceAlpha',.6)
chART.set_axis_properties(PlotProps)
xlim([3 70])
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

hold on
XLim = xlim;
YLim = ylim;
LineWidths = linspace(0.5, 3, nBins);
LineColor = [.15 .15 .15];
XText = XLim(2) + 0.01 * range(XLim);

for BinIdx = 1:nBins
    Indexes = Classes == BinIdx;
    XGroup = Metadata.Age(Indexes);
    YGroup = Y(Indexes);
    Nans = isnan(XGroup) | isnan(YGroup);
    XGroup(Nans) = [];
    YGroup(Nans) = [];

    if numel(XGroup) < 30 || numel(unique(XGroup)) < 2 || numel(unique(YGroup)) < 2
        continue
    end

    [RGroup, PGroup] = corr(XGroup, YGroup, 'Rows', 'complete');
    NGroup = numel(XGroup);

    Fit = polyfit(XGroup, YGroup, 1);
    XFit = XLim;
    YFit = polyval(Fit, XFit);

    if PGroup < .05
        LineStyle = '-';
    else
        LineStyle = '--';
    end

    plot(XFit, YFit, 'Color', LineColor, 'LineWidth', LineWidths(BinIdx), 'LineStyle', LineStyle)

    Rstr = num2str(RGroup, '%.2f');
    Rstr = replace(Rstr, '0.', '.');
    Rstr = replace(Rstr, '-0.', '-.');
    YText = min(max(YFit(end), YLim(1)), YLim(2));
    text(XText, YText, ['R=', Rstr], ...
        'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.AxisSize, ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', ...
        'Color', LineColor)

    fprintf('Amplitude bin %d [%.3g, %.3g]: R = %.3f, p = %.3g, N = %d\n', ...
        BinIdx, AmplitudeEdges(BinIdx), AmplitudeEdges(BinIdx + 1), RGroup, PGroup, NGroup)
end
end


function ColumnName = replace_peak_measure(ColumnName, NewMeasure)
ColumnName = regexprep(ColumnName, '_Peak[^_]+_', ['_', NewMeasure, '_']);
end

