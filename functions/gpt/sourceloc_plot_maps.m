function Figure = sourceloc_plot_maps(Geometry, ParcelIndex, ParcelPower, BandLabel, PlotProps, SleepStage)
% Normal and inflated views share the same parcel values and color scale.
% Positions must be in MNI orientation: x left/right, y posterior/anterior,
% z inferior/superior. Unassigned parcels and missing fits are shown in gray.

arguments
    Geometry (1, 1) struct
    ParcelIndex (:, 1) double
    ParcelPower (:, 1) double
    BandLabel
    PlotProps (1, 1) struct
    SleepStage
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
    ColorPadding = max(abs(ValidPower(1))*PlotProps.SourceMaps.ColorPaddingFraction, ...
        PlotProps.SourceMaps.MinColorPadding);
    ColorLimits = ValidPower(1) + [-ColorPadding ColorPadding];
else
    ColorLimits = [min(ValidPower) max(ValidPower)];
end

% True-color vertices preserve a separate missing-data color. Their values
% are copies of parcel means, not interpolated source power estimates.
PowerColors = PlotProps.SourceMaps.Colormap;
VertexColors = repmat(PlotProps.SourceMaps.MissingColor, size(NormalSurface.pos, 1), 1);
AssignedVertices = find(ParcelIndex > 0);
for VertexIdx = reshape(AssignedVertices, 1, [])
    VertexPower = ParcelPower(ParcelIndex(VertexIdx));
    if ~isfinite(VertexPower)
        continue
    end
    ColorIdx = 1 + round((size(PowerColors, 1)-1) * (VertexPower - ColorLimits(1)) / diff(ColorLimits));
    ColorIdx = min(size(PowerColors, 1), max(1, ColorIdx));
    VertexColors(VertexIdx, :) = PowerColors(ColorIdx, :);
end

Hemisphere = Geometry.Hemisphere(:);
if numel(Hemisphere) ~= size(NormalSurface.pos, 1)
    error('Hemisphere assignments and surface vertices do not match.')
end

Figure = figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width PlotProps.Figure.Height], 'Color', 'w');
ViewNames = PlotProps.SourceMaps.ViewNames;
ViewAngles = PlotProps.SourceMaps.ViewAngles;
ViewHemispheres = PlotProps.SourceMaps.ViewHemispheres;
Layout = tiledlayout(Figure, 2, numel(ViewNames), 'Padding', 'compact', 'TileSpacing', 'compact');

for SurfaceIdx = 1:2
    if SurfaceIdx == 1
        Surface = NormalSurface;
        SurfaceLabel = 'Normal';
    elseif HasInflatedSurface
        Surface = InflatedSurface;
        SurfaceLabel = 'Inflated';
    else
        for ViewIdx = 1:numel(ViewNames)
            Axes = nexttile(Layout);
            axis(Axes, 'off')
            text(Axes, .5, .5, 'Inflated surface not supplied', ...
                'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                'FontSize', PlotProps.SourceMaps.TitleFontSize)
        end
        continue
    end

    for ViewIdx = 1:numel(ViewNames)
        Axes = nexttile(Layout);
        Faces = Surface.tri;
        HemisphereIdx = ViewHemispheres(ViewIdx);
        if HemisphereIdx > 0
            KeepFaces = all(Hemisphere(Faces) == HemisphereIdx, 2);
            Faces = Faces(KeepFaces, :);
        end

        CortexPatch = patch(Axes, 'Vertices', Surface.pos, 'Faces', Faces, ...
            'FaceVertexCData', VertexColors, 'FaceColor', 'interp', ...
            'EdgeColor', 'none', 'FaceLighting', 'none')
        axis(Axes, 'equal', 'tight', 'off')
        view(Axes, ViewAngles(ViewIdx, :))
        set(Axes, 'Projection', 'orthographic')
        if SurfaceIdx == 1 && PlotProps.SourceMaps.NormalSurfaceLighting
            % Gentle matte shading makes folds visible without bright glare.
            set(CortexPatch, 'FaceLighting', 'gouraud', ...
                'AmbientStrength', PlotProps.SourceMaps.NormalAmbientStrength, ...
                'DiffuseStrength', PlotProps.SourceMaps.NormalDiffuseStrength, ...
                'SpecularStrength', 0)
            light(Axes, 'Position', campos(Axes)-camtarget(Axes), 'Style', 'infinite')
        end
        colormap(Axes, PowerColors)
        caxis(Axes, ColorLimits)
        ColorAxes = Axes;
        title(Axes, [SurfaceLabel ' | ' ViewNames{ViewIdx}], ...
            'FontSize', PlotProps.SourceMaps.TitleFontSize, 'Interpreter', 'none')
    end
end

if ~isempty(ValidPower)
    Colorbar = colorbar(ColorAxes);
    Colorbar.Layout.Tile = 'east';
    Colorbar.Label.String = 'Mean periodic power (pp)';
end
title(Layout, [char(string(BandLabel)) ' | ' char(string(SleepStage)) ...
    ' | mean of participant band power'], ...
    'Interpreter', 'none')
if isempty(ValidPower)
    subtitle(Layout, 'No valid band-power values; gray surfaces represent missing data')
else
    ValidParcelIndexes = find(isfinite(ParcelPower));
    [~, HighestPowerIdx] = max(ParcelPower(ValidParcelIndexes));
    HighestParcelIndex = ValidParcelIndexes(HighestPowerIdx);
    subtitle(Layout, ['Highest value: ' char(string(Geometry.ParcelLabels{HighestParcelIndex}))], ...
        'Interpreter', 'none')
end

% Keep manuscript typeface consistent without changing cortical geometry.
if isfield(PlotProps, 'Text') && isfield(PlotProps.Text, 'FontName')
    set(findall(Figure, '-property', 'FontName'), 'FontName', PlotProps.Text.FontName)
end

end
