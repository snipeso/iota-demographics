function [Geometry, HeadModel, Electrodes] = sourcelocGeometry(EEG, Parameters, MontageChanlocs)
% Load matched MNI template geometry and explicitly aligned EGI electrodes.
arguments
    EEG
    Parameters
    MontageChanlocs = EEG.chanlocs;
end

Paths = Parameters.Paths;
FieldTripDir = fileparts(which('ft_defaults'));
HeadModelFile = Paths.TemplateModel;
if isempty(HeadModelFile)
    HeadModelFile = fullfile(FieldTripDir, 'template', 'headmodel', 'standard_bem.mat');
end
NormalFile = Paths.NormalSurface;
if isempty(NormalFile)
    NormalFile = fullfile(FieldTripDir, 'template', 'sourcemodel', 'cortex_5124.surf.gii');
end
AtlasFile = Paths.Atlas;
if isempty(AtlasFile)
    AtlasFile = fullfile(FieldTripDir, 'template', 'atlas', 'aal', 'ROI_MNI_V4.nii');
end

HeadModel = ft_read_headmodel(HeadModelFile);
HeadModel = ft_convert_units(HeadModel, 'mm');
NormalSurface = ft_read_headshape(NormalFile);
NormalSurface = ft_convert_units(NormalSurface, 'mm');
% Configured replacement surfaces must also be in MNI coordinates.
NormalSurface.coordsys = 'mni';
assert(size(NormalSurface.pos, 2)==3 && all(isfinite(NormalSurface.pos(:))), ...
    'Invalid normal cortical surface coordinates.')

if ~isempty(Paths.InflatedSurface)
    InflatedSurface = ft_read_headshape(Paths.InflatedSurface);
    assert(size(InflatedSurface.pos, 1)==size(NormalSurface.pos, 1), ...
        'Normal and inflated surfaces must have identical vertex order.')
    assert(isequal(InflatedSurface.tri, NormalSurface.tri), ...
        'Normal and inflated surfaces must have identical indexed faces.')
    InflationMethod = 'provided matched surface';
else
    assert(exist('spm_mesh_inflate', 'file')==2, ...
        ['Add SPM12 to the MATLAB path for official cortical mesh inflation, ', ...
        'or set Paths.InflatedSurface to a matched inflated mesh.'])
    Mesh = [];
    Mesh.vertices = NormalSurface.pos;
    Mesh.faces = NormalSurface.tri;
    Mesh = spm_mesh_inflate(Mesh, Parameters.Source.InflationSteps, 0);
    InflatedSurface = NormalSurface;
    InflatedSurface.pos = Mesh.vertices;
    InflationMethod = 'SPM spm_mesh_inflate (display only)';
end

if isempty(Parameters.Source.AlignmentFile)
    Parameters.Source.AlignmentFile = fullfile(Paths.SourceLoc, 'EGI128_AlignedElectrodes.mat');
end
if isempty(Parameters.Source.ElectrodeTransform) && ~exist(Parameters.Source.AlignmentFile, 'file')
    % First use opens FieldTrip's alignment interface. Subsequent recordings
    % reuse the result only when original channel coordinates match exactly.
    MontageEEG = EEG;
    MontageEEG.chanlocs = MontageChanlocs;
    sourcelocAlignElectrodes(MontageEEG, Parameters);
end
if isempty(Parameters.Source.ElectrodeTransform) && exist(Parameters.Source.AlignmentFile, 'file')
    Alignment = load(Parameters.Source.AlignmentFile, 'Electrodes', 'HeadModelFile');
    assert(isfield(Alignment, 'HeadModelFile') && strcmp(Alignment.HeadModelFile, HeadModelFile), ...
        'Alignment belongs to another head model; use a new AlignmentFile.');
    Electrodes = Alignment.Electrodes;
    assert(strcmp(Electrodes.coordsys, 'mni') && strcmp(Electrodes.unit, 'mm'), ...
        'Saved electrodes must be explicitly aligned to the MNI model in mm.')
    assert(isfield(Electrodes, 'OriginalLabels') && isfield(Electrodes, 'OriginalPositions'), ...
        'Aligned electrodes need original montage provenance; rerun sourcelocAlignElectrodes.')
    [Matched, OriginalIndexes] = ismember({EEG.chanlocs.labels}', Electrodes.OriginalLabels);
    assert(all(Matched), 'Aligned template does not contain the current montage.')
    CurrentPositions = [[EEG.chanlocs.X]' [EEG.chanlocs.Y]' [EEG.chanlocs.Z]'];
    assert(isequaln(CurrentPositions, Electrodes.OriginalPositions(OriginalIndexes, :)), ...
        'Original chanlocs changed; do not reuse an alignment from another montage.')
else
    assert(~isempty(Parameters.Source.ElectrodeUnit), ...
        'Set Source.ElectrodeUnit to the actual unit of EEG.chanlocs XYZ.')
    assert(isequal(size(Parameters.Source.ElectrodeTransform), [4 4]), ...
        ['Configure the electrode-to-MNI-mm transform or save aligned electrodes ', ...
        'with sourcelocAlignElectrodes. EEGLAB coordinates are not MNI coordinates.'])
    Electrodes = [];
    Electrodes.label = {EEG.chanlocs.labels}';
    Electrodes.elecpos = [[EEG.chanlocs.X]' [EEG.chanlocs.Y]' [EEG.chanlocs.Z]'];
    Electrodes.chanpos = Electrodes.elecpos;
    Electrodes.unit = Parameters.Source.ElectrodeUnit;
    Electrodes = ft_convert_units(Electrodes, 'mm');
    Electrodes = ft_transform_geometry(Parameters.Source.ElectrodeTransform, Electrodes);
    Electrodes.coordsys = 'mni';
end

[HasPosition, ChannelIndexes] = ismember({EEG.chanlocs.labels}', Electrodes.label);
assert(all(HasPosition), 'Aligned electrode file is missing a retained EEG channel.')
Electrodes.label = Electrodes.label(ChannelIndexes);
Electrodes.elecpos = Electrodes.elecpos(ChannelIndexes, :);
Electrodes.chanpos = Electrodes.chanpos(ChannelIndexes, :);
% Identity transform is correct for ordinary EEG point electrodes.
Electrodes.tra = eye(numel(ChannelIndexes));
assert(all(isfinite(Electrodes.chanpos(:))), 'Electrodes contain invalid coordinates.')

Atlas = ft_read_atlas(AtlasFile);
Atlas = ft_convert_units(Atlas, 'mm');
assert(isfield(Atlas, 'tissue') && isfield(Atlas, 'tissuelabel'), ...
    'Use a volumetric MNI tissue atlas, such as FieldTrip AAL.')
AllowedLabels = true(numel(Atlas.tissuelabel), 1);
for LabelIdx = 1:numel(Atlas.tissuelabel)
    AllowedLabels(LabelIdx) = ~any(contains(Atlas.tissuelabel{LabelIdx}, ...
        Parameters.Source.ExcludedParcelLabels, 'IgnoreCase', true));
end

% Assign only nearby cortical atlas voxels. Do not pull labels from distant
% structures when the cortical mesh falls outside a labeled voxel.
InverseTransform = inv(Atlas.transform);
VoxelPositions = [NormalSurface.pos ones(size(NormalSurface.pos, 1), 1)]*InverseTransform';
VoxelSpacing = vecnorm(Atlas.transform(1:3, 1:3));
SearchRadius = ceil(Parameters.Source.AtlasMaxDistance/min(VoxelSpacing));
ParcelIndex = zeros(size(NormalSurface.pos, 1), 1);
AtlasDistance = nan(size(ParcelIndex));
for SourceIdx = 1:numel(ParcelIndex)
    Center = round(VoxelPositions(SourceIdx, 1:3));
    [VoxelX, VoxelY, VoxelZ] = ndgrid( ...
        max(1, Center(1)-SearchRadius):min(Atlas.dim(1), Center(1)+SearchRadius), ...
        max(1, Center(2)-SearchRadius):min(Atlas.dim(2), Center(2)+SearchRadius), ...
        max(1, Center(3)-SearchRadius):min(Atlas.dim(3), Center(3)+SearchRadius));
    if isempty(VoxelX); continue; end
    VoxelLabels = double(Atlas.tissue(sub2ind(Atlas.dim, VoxelX(:), VoxelY(:), VoxelZ(:))));
    Valid = VoxelLabels>0 & VoxelLabels<=numel(AllowedLabels);
    Valid(Valid) = AllowedLabels(VoxelLabels(Valid));
    if ~any(Valid); continue; end
    AtlasPositions = [VoxelX(Valid) VoxelY(Valid) VoxelZ(Valid) ones(nnz(Valid), 1)]*Atlas.transform';
    Distances = vecnorm(AtlasPositions(:, 1:3)-NormalSurface.pos(SourceIdx, :), 2, 2);
    [Distance, ClosestIdx] = min(Distances);
    if Distance > Parameters.Source.AtlasMaxDistance; continue; end
    Labels = VoxelLabels(Valid);
    ParcelIndex(SourceIdx) = Labels(ClosestIdx);
    AtlasDistance(SourceIdx) = Distance;
end

assert(any(ParcelIndex>0), 'No cortical vertices mapped to the atlas. Check MNI geometry.')
Geometry = [];
Geometry.NormalSurface = NormalSurface;
Geometry.InflatedSurface = InflatedSurface;
Geometry.ParcelIndex = ParcelIndex;
Geometry.ParcelLabels = Atlas.tissuelabel(:);
Geometry.AtlasDistance = AtlasDistance;
Geometry.Hemisphere = zeros(size(ParcelIndex));
Geometry.Hemisphere(NormalSurface.pos(:, 1)<0) = 1;
Geometry.Hemisphere(NormalSurface.pos(:, 1)>0) = 2;
Geometry.HeadModelFile = HeadModelFile;
Geometry.NormalSurfaceFile = NormalFile;
Geometry.InflatedSurfaceFile = Paths.InflatedSurface;
Geometry.InflationMethod = InflationMethod;
Geometry.InflationFunction = which('spm_mesh_inflate');
Geometry.AlignmentFile = Parameters.Source.AlignmentFile;
Geometry.AtlasFile = AtlasFile;
Geometry.Coordinates = 'MNI mm';

end
