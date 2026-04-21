function [PatchHandles, TextHandles, Counts, Percentages] = plot_category_pie(Data, Labels, Colors, PlotProps)
arguments
    Data
    Labels (1, :) cell
    Colors (:, 3) double
    PlotProps struct
end

Axes = gca;
OriginalPosition = Axes.Position;
OriginalOuterPosition = Axes.OuterPosition;
OriginalActivePositionProperty = Axes.ActivePositionProperty;

if ~iscategorical(Data)
    Data = categorical(Data, Labels, Labels);
else
    Data = reordercats(categorical(Data), Labels);
end

Counts = countcats(Data);
Total = sum(Counts);

if Total == 0
    PatchHandles = gobjects(0);
    TextHandles = gobjects(0);
    Percentages = zeros(size(Counts));
    axis off
    Axes.Position = OriginalPosition;
    Axes.OuterPosition = OriginalOuterPosition;
    Axes.ActivePositionProperty = OriginalActivePositionProperty;
    return
end

Percentages = 100 * Counts / Total;
HandleVector = pie(Counts, repmat({''}, size(Counts)));
[PatchHandles, TextHandles] = split_pie_handles(HandleVector);
DefaultTextHandles = TextHandles;

for SliceIdx = 1:numel(PatchHandles)
    PatchHandles(SliceIdx).FaceColor = Colors(SliceIdx, :);
    PatchHandles(SliceIdx).EdgeColor = 'w';
    PatchHandles(SliceIdx).LineWidth = 1;
end

TextHandles = gobjects(numel(PatchHandles), 1);
for TextIdx = 1:numel(DefaultTextHandles)
    if isgraphics(DefaultTextHandles(TextIdx))
        delete(DefaultTextHandles(TextIdx))
    end
end

for SliceIdx = 1:numel(PatchHandles)
    [XText, YText] = get_slice_text_position(PatchHandles(SliceIdx), 0.64);
    TextHandles(SliceIdx) = text(XText, YText, sprintf('%s\n%s', Labels{SliceIdx}, format_percent(Percentages(SliceIdx))), ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', ...
        'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.AxisSize, ...
        'FontWeight', 'bold', ...
        'Color', pick_text_color(Colors(SliceIdx, :)));
end

axis tight
axis off
Axes.ActivePositionProperty = 'position';
Axes.Position = OriginalPosition;
Axes.OuterPosition = OriginalOuterPosition;
Axes.ActivePositionProperty = OriginalActivePositionProperty;
end


function [PatchHandles, TextHandles] = split_pie_handles(HandleVector)
PatchHandles = gobjects(0);
TextHandles = gobjects(0);

for HandleIdx = 1:numel(HandleVector)
    switch lower(HandleVector(HandleIdx).Type)
        case 'patch'
            PatchHandles(end + 1, 1) = HandleVector(HandleIdx); %#ok<AGROW>
        case 'text'
            TextHandles(end + 1, 1) = HandleVector(HandleIdx); %#ok<AGROW>
    end
end
end


function Label = format_percent(Value)
if Value < 1 && Value > 0
    Label = '<1%';
elseif abs(Value - round(Value)) < 1e-6
    Label = sprintf('%.0f%%', Value);
else
    Label = sprintf('%.1f%%', Value);
end
end


function TextColor = pick_text_color(FaceColor)
Luminance = 0.2126 * FaceColor(1) + 0.7152 * FaceColor(2) + 0.0722 * FaceColor(3);
if Luminance > 0.7
    TextColor = [0.1 0.1 0.1];
else
    TextColor = [1 1 1];
end
end


function [XText, YText] = get_slice_text_position(PatchHandle, RadiusScale)
XData = PatchHandle.XData(:);
YData = PatchHandle.YData(:);

Keep = ~(abs(XData) < 1e-8 & abs(YData) < 1e-8);
XArc = XData(Keep);
YArc = YData(Keep);

Angles = unwrap(atan2(YArc, XArc));
MidAngle = mean([min(Angles), max(Angles)]);
Radius = RadiusScale * max(hypot(XArc, YArc));

XText = Radius * cos(MidAngle);
YText = Radius * sin(MidAngle);
end
