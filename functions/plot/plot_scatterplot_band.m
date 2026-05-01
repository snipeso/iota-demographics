function plot_scatterplot_band(Metadata, XColumn, YColumn, SizeColumn, ColorColumn, PlotProps, SizeEdges, CLim, TryPolyFit)
arguments
    Metadata table
    XColumn (1, :) char
    YColumn (1, :) char
    SizeColumn (1, :) char
    ColorColumn (1, :) char
    PlotProps struct
    SizeEdges (1, :) double = [-inf, inf]
    CLim (1, :) double = []
    TryPolyFit (1, 1) logical = false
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

scatter(X, Y, MarkerSizes(SizeClass), Color, 'filled', 'MarkerFaceAlpha', .6)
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

    if TryPolyFit
        BestDegree = 1;
        BestAdjR2 = -inf;
        for Degree = 1:2
            if NGroup <= Degree + 1; continue; end
            FitTmp = polyfit(XGroup, YGroup, Degree);
            YFitTmp = polyval(FitTmp, XGroup);
            SS_res_tmp = sum((YGroup - YFitTmp).^2);
            SS_tot_tmp = sum((YGroup - mean(YGroup)).^2);
            if SS_tot_tmp == 0; continue; end
            R2tmp = 1 - SS_res_tmp / SS_tot_tmp;
            AdjR2 = 1 - (1 - R2tmp) * (NGroup - 1) / (NGroup - Degree - 1);
            if AdjR2 > BestAdjR2
                BestAdjR2 = AdjR2;
                BestDegree = Degree;
            end
        end
        FitDegree = BestDegree;
    else
        FitDegree = 1;
    end

    Fit = polyfit(XGroup, YGroup, FitDegree);

    if FitDegree == 1
        [RValue, PGroup] = corr(XGroup, YGroup, 'Rows', 'complete');
        XFit = XLim;
        RLabel = 'R';
    else
        YFitGroup = polyval(Fit, XGroup);
        SS_res = sum((YGroup - YFitGroup).^2);
        SS_tot = sum((YGroup - mean(YGroup)).^2);
        RValue = 1 - SS_res / SS_tot;
        if SS_tot > 0 && NGroup > FitDegree + 1
            F = ((SS_tot - SS_res) / FitDegree) / (SS_res / (NGroup - FitDegree - 1));
            PGroup = 1 - fcdf(F, FitDegree, NGroup - FitDegree - 1);
        else
            PGroup = 1;
        end
        XFit = linspace(XLim(1), XLim(2), 100);
        RLabel = 'R^2';
    end

    YFit = polyval(Fit, XFit);

    if PGroup < .05
        LineStyle = '-';
    else
        LineStyle = '--';
    end

    plot(XFit, YFit, 'Color', LineColor, 'LineWidth', LineWidths(BinIdx), 'LineStyle', LineStyle)

    Rstr = num2str(RValue, '%.2f');
    Rstr = replace(Rstr, '0.', '.');
    Rstr = replace(Rstr, '-0.', '-.');
    YText = min(max(YFit(end), YLim(1)), YLim(2));
    text(XText, YText, [RLabel, '=', Rstr], ...
        'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.AxisSize, ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', ...
        'Color', LineColor)

    fprintf('Size bin %d [%.3g, %.3g]: %s = %.3f, p = %.3g, N = %d\n', ...
        BinIdx, SizeEdges(BinIdx), SizeEdges(BinIdx + 1), RLabel, RValue, PGroup, NGroup)
end
end
