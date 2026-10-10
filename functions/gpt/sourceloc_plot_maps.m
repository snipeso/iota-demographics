function Figure = sourceloc_plot_maps(Geometry, ParcelIndex, ParcelPower, BandLabel, PlotProps)
% Normal and inflated views share the same parcel values and color scale.
% Positions must be in MNI orientation: x left/right, y posterior/anterior,
% z inferior/superior. Unassigned parcels and missing fits are shown in gray.

arguments
    Geometry (1, 1) struct
    ParcelIndex (:, 1) double
    ParcelPower (:, 1) double
    BandLabel
    PlotProps (1, 1) struct
end

NormalSurface = Geometry.NormalSurface;
if numel(ParcelIndex) ~= size(NormalSurface.pos, 1)
    error('Parcel assignments and cortical surface vertices do not match.')
end
if any(ParcelIndex < 0 | ParcelIndex > numel(ParcelPower) | ...
        ParcelIndex ~= round(ParcelIndex))
    error('Surface parcel indexes must be zero or valid parcel numbers.')
end

HasInflatedSurface = isfield(Geometry, 'InflatedSurface') && ...
    ~isempty(Geometry.InflatedSurface);
if HasInflatedSurface
    InflatedSurface = Geometry.InflatedSurface;
    if size(InflatedSurface.pos, 1) ~= size(NormalSurface.pos, 1) || ...
            ~isequal(InflatedSurface.tri, NormalSurface.tri)
        error('Inflated and normal surfaces must have corresponding vertices and faces.')
    end
else
    warning('SourceLoc:NoInflatedSurface', ...
        'No matching inflated surface supplied. Figure labels the missing views.')
end

ValidPower = ParcelPower(isfinite(ParcelPower));
if isempty(ValidPower)
    ColorLimits = [0 1];
elseif min(ValidPower) == max(ValidPower)
    ColorPadding = max(abs(ValidPower(1)) * .05, .01);
    ColorLimits = ValidPower(1) + [-ColorPadding ColorPadding];
else
    ColorLimits = [min(ValidPower) max(ValidPower)];
end

% True-color vertices preserve a separate missing-data color. Their values
% are copies of parcel means, not interpolated source power estimates.
Colors = parula(256);
VertexColors = repmat([.75 .75 .75], size(NormalSurface.pos, 1), 1);
AssignedVertices = find(ParcelIndex > 0);
for VertexIdx = reshape(AssignedVertices, 1, [])
    Value = ParcelPower(ParcelIndex(VertexIdx));
    if ~isfinite(Value)
        continue
    end
    ColorIdx = 1 + round(255 * (Value - ColorLimits(1)) / diff(ColorLimits));
    ColorIdx = min(256, max(1, ColorIdx));
    VertexColors(VertexIdx, :) = Colors(ColorIdx, :);
end

Hemisphere = Geometry.Hemisphere(:);
if numel(Hemisphere) ~= size(NormalSurface.pos, 1)
    error('Hemisphere assignments and surface vertices do not match.')
end

Figure = figure('Units', 'centimeters', 'Position', [0 0 30 14], 'Color', 'w');
Grid = tiledlayout(Figure, 2, 6, 'Padding', 'compact', 'TileSpacing', 'compact');
ViewNames = {'Left lateral', 'Left medial', 'Right lateral', ...
    'Right medial', 'Dorsal', 'Ventral'};
ViewAngles = [-90 0; 90 0; 90 0; -90 0; 0 90; 0 -90];
ViewHemispheres = [1 1 2 2 0 0];

for SurfaceIdx = 1:2
    if SurfaceIdx == 1
        Surface = NormalSurface;
        SurfaceLabel = 'Normal';
    elseif HasInflatedSurface
        Surface = InflatedSurface;
        SurfaceLabel = 'Inflated';
    else
        for ViewIdx = 1:6
            Axes = nexttile(Grid);
            axis(Axes, 'off')
            text(Axes, .5, .5, 'Inflated surface not supplied', ...
                'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                'FontSize', 8)
        end
        continue
    end

    for ViewIdx = 1:6
        Axes = nexttile(Grid);
        Faces = Surface.tri;
        HemisphereIdx = ViewHemispheres(ViewIdx);
        if HemisphereIdx > 0
            KeepFaces = all(Hemisphere(Faces) == HemisphereIdx, 2);
            Faces = Faces(KeepFaces, :);
        end

        patch(Axes, 'Vertices', Surface.pos, 'Faces', Faces, ...
            'FaceVertexCData', VertexColors, 'FaceColor', 'interp', ...
            'EdgeColor', 'none', 'FaceLighting', 'none')
        axis(Axes, 'equal', 'tight', 'off')
        view(Axes, ViewAngles(ViewIdx, :))
        set(Axes, 'Projection', 'orthographic')
        colormap(Axes, Colors)
        caxis(Axes, ColorLimits)
        ColorAxes = Axes;
        title(Axes, [SurfaceLabel ' | ' ViewNames{ViewIdx}], ...
            'FontSize', 9, 'Interpreter', 'none')
    end
end

Colorbar = colorbar(ColorAxes);
Colorbar.Layout.Tile = 'east';
Colorbar.Label.String = 'Mean periodic power (pp)';
title(Grid, [char(string(BandLabel)) ' | REM | mean of participant custom-band power'], ...
    'Interpreter', 'none')
subtitle(Grid, 'Gray: unassigned parcel or no valid fit/band; participant counts in accompanying tables')

% Keep manuscript typeface consistent without changing cortical geometry.
if isfield(PlotProps, 'Text') && isfield(PlotProps.Text, 'FontName')
    set(findall(Figure, '-property', 'FontName'), 'FontName', PlotProps.Text.FontName)
end

end
