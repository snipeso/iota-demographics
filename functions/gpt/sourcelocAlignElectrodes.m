function Electrodes = sourcelocAlignElectrodes(EEG, Parameters)
% Align manufacturer HydroCel128 coordinates to the MNI template scalp.
% Save the result separately and reuse it only for the same montage/geometry.
arguments
    EEG
    Parameters
end

assert(~isempty(Parameters.Source.ElectrodeUnit), ...
    'Set Source.ElectrodeUnit to the manufacturer electrode template unit.')
assert(~isempty(Parameters.Source.AlignmentFile), ...
    'Set Source.AlignmentFile to the MAT file for the aligned electrodes.')
HeadModelFile = Parameters.Paths.TemplateModel;
HeadModel = ft_convert_units(ft_read_headmodel(HeadModelFile), 'mm');
Electrodes = ft_read_sens(Parameters.Paths.ElectrodeTemplate);
Electrodes.unit = Parameters.Source.ElectrodeUnit;
Electrodes = ft_convert_units(Electrodes, 'mm');
assert(all(isfinite(Electrodes.elecpos(:))), 'Missing manufacturer electrode coordinates.')

if isempty(Parameters.Source.ElectrodeTransform)
    % The standard_1005 fiducials belong to the configured standard BEM.
    TemplateFiducials = ft_read_sens(Parameters.Paths.TemplateFiducials);
    TemplateFiducials = ft_convert_units(TemplateFiducials, 'mm');
    FiducialLabels = {'FidNz', 'FidT9', 'FidT10'};
    [Matched, FiducialIndexes] = ismember({'Nz', 'LPA', 'RPA'}, TemplateFiducials.label);
    assert(all(Matched), 'MNI template is missing nasion/LPA/RPA fiducials.')
    TargetFiducials = [];
    TargetFiducials.label = FiducialLabels';
    TargetFiducials.elecpos = TemplateFiducials.elecpos(FiducialIndexes, :);
    TargetFiducials.unit = 'mm';
    TargetFiducials.coordsys = 'mni';
    Configuration = [];
    Configuration.method = 'fiducial';
    Configuration.fiducial = FiducialLabels;
    Configuration.target = TargetFiducials;
    Electrodes = ft_electroderealign(Configuration, Electrodes);
end

% Fit the full 128-electrode net, irrespective of recording-specific losses.
ManufacturerLabels = cellstr("E" + string((1:128)'));
[Matched, ManufacturerIndexes] = ismember(ManufacturerLabels, Electrodes.label);
assert(all(Matched), 'Expected manufacturer electrodes E1 through E128.')
ManufacturerPositions = Electrodes.elecpos(ManufacturerIndexes, :);
Electrodes = [];
Electrodes.label = ManufacturerLabels;
Electrodes.elecpos = ManufacturerPositions;
Electrodes.chanpos = Electrodes.elecpos;
Electrodes.tra = eye(128);
Electrodes.unit = 'mm';
Electrodes.coordsys = 'mni';

% The outer scalp compartment is selected by enclosed surface volume, not
% by assuming the BEM boundary order used by a particular toolbox release.
SurfaceVolumes = zeros(numel(HeadModel.bnd), 1);
for SurfaceIdx = 1:numel(HeadModel.bnd)
    Surface = HeadModel.bnd(SurfaceIdx);
    TriangleVertices1 = Surface.pos(Surface.tri(:, 1), :);
    TriangleVertices2 = Surface.pos(Surface.tri(:, 2), :);
    TriangleVertices3 = Surface.pos(Surface.tri(:, 3), :);
    SurfaceVolumes(SurfaceIdx) = abs(sum(dot(TriangleVertices1, cross(TriangleVertices2, TriangleVertices3, 2), 2))/6);
end
[~, ScalpIdx] = max(SurfaceVolumes);
if isempty(Parameters.Source.ElectrodeTransform)
    Configuration = [];
    Configuration.method = 'headshape';
    Configuration.warp = 'globalrescale';
    Configuration.headshape = HeadModel.bnd(ScalpIdx);
    Electrodes = ft_electroderealign(Configuration, Electrodes);
    Configuration = [];
    Configuration.method = 'project';
    Configuration.headshape = HeadModel.bnd(ScalpIdx);
    Electrodes = ft_electroderealign(Configuration, Electrodes);
else
    assert(isequal(size(Parameters.Source.ElectrodeTransform), [4 4]), ...
        'ElectrodeTransform must map manufacturer mm coordinates to MNI mm.')
    Electrodes = ft_transform_geometry(Parameters.Source.ElectrodeTransform, Electrodes);
end

% Read aliases from the original channel map rather than guessing from row order.
ChannelMap = readtable(Parameters.Paths.ElectrodeLabels, 'FileType', 'text', ...
    'Format', '%f%f%f%s', 'ReadVariableNames', false);
ChannelLabels = string({EEG.chanlocs.labels})';
[MatchedAliases, AliasIndexes] = ismember(lower(ChannelLabels), lower(string(ChannelMap.Var4)));
ElectrodeNumbers = str2double(erase(upper(ChannelLabels), 'E'));
ElectrodeNumbers(MatchedAliases) = ChannelMap.Var1(AliasIndexes(MatchedAliases));
assert(all(isfinite(ElectrodeNumbers) & ElectrodeNumbers >= 1 & ...
    ElectrodeNumbers <= 128 & ElectrodeNumbers == floor(ElectrodeNumbers)), ...
    'An EEG label cannot be mapped to HydroCel E1-E128; Cz must remain excluded.')
assert(numel(unique(ElectrodeNumbers)) == numel(ElectrodeNumbers), ...
    'Multiple EEG labels map to the same HydroCel electrode.')
Electrodes.label = cellstr(ChannelLabels);
Electrodes.elecpos = Electrodes.elecpos(ElectrodeNumbers, :);
Electrodes.chanpos = Electrodes.elecpos;
Electrodes.tra = eye(numel(ChannelLabels));
Electrodes.coordsys = 'mni';
Electrodes.unit = 'mm';
Electrodes.OriginalLabels = {EEG.chanlocs.labels}';
Electrodes.OriginalPositions = [[EEG.chanlocs.X]' [EEG.chanlocs.Y]' [EEG.chanlocs.Z]'];
Electrodes.TemplateFile = Parameters.Paths.ElectrodeTemplate;
Electrodes.ManufacturerLabels = ManufacturerLabels(ElectrodeNumbers);
Electrodes.AlignmentMethod = 'fiducial, global scalp rescale, scalp projection';
if ~isempty(Parameters.Source.ElectrodeTransform)
    Electrodes.AlignmentMethod = 'provided manufacturer-mm to MNI-mm transform';
end
save(Parameters.Source.AlignmentFile, 'Electrodes', 'HeadModelFile', 'Parameters')

end
