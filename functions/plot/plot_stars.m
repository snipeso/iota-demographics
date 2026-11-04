function plot_stars(p_values, X, PlotProps, YLims)
arguments
    p_values (:, 1) double
    X (:, 2) double
    PlotProps struct
    YLims (1, 2) double = ylim
end

Range = diff(YLims);
Step = 0.12 * Range;
% TextOffset = 0.001 * Range;
TextOffset = -0.2;

ylim([YLims(1), YLims(2) + numel(p_values) * Step])

hold on
for Idx = 1:numel(p_values)
    p = p_values(Idx);
    if p >= .1 || isnan(p)
        continue
    end

    if p <= .001
        Stars = '***';
    elseif p <= .01
        Stars = '**';
    elseif p <= .05
        Stars = '*';
    else
        Stars = '';
    end

    Y = YLims(2) + (Idx - 1) * Step;
    plot(X(Idx, :), [Y Y], 'k', 'LineWidth', 1);

    if ~isempty(Stars)
        text(mean(X(Idx, :)), Y + TextOffset, Stars, ...
            'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', ...
            'FontName', PlotProps.Text.FontName, ...
            'FontSize', PlotProps.Text.AxisSize);
    end
end
end
