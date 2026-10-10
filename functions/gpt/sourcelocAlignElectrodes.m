function Electrodes = sourcelocAlignElectrodes(EEG, Parameters)
% Interactively align actual EGI chanlocs with the MNI template scalp.
% Save the result separately and reuse it only for the same montage/geometry.
arguments
    EEG
    Parameters
end

assert(~isempty(Parameters.Source.ElectrodeUnit), ...
    'Set Source.ElectrodeUnit to the actual chanlocs XYZ unit before alignment.')
assert(~isempty(Parameters.Source.AlignmentFile), ...
    'Set Source.AlignmentFile to the MAT file for the aligned electrodes.')
HeadModelFile = Parameters.Paths.TemplateModel;
if isempty(HeadModelFile)
    HeadModelFile = fullfile(fileparts(which('ft_defaults')), ...
        'template', 'headmodel', 'standard_bem.mat');
end
HeadModel = ft_convert_units(ft_read_headmodel(HeadModelFile), 'mm');
Electrodes = [];
Electrodes.label = {EEG.chanlocs.labels}';
Electrodes.elecpos = [[EEG.chanlocs.X]' [EEG.chanlocs.Y]' [EEG.chanlocs.Z]'];
Electrodes.chanpos = Electrodes.elecpos;
Electrodes.unit = Parameters.Source.ElectrodeUnit;
Electrodes = ft_convert_units(Electrodes, 'mm');
assert(all(isfinite(Electrodes.elecpos(:))), 'Missing Cartesian channel coordinates.')

% The outer scalp compartment is selected by enclosed surface volume, not
% by assuming the BEM boundary order used by a particular toolbox release.
Volumes = zeros(numel(HeadModel.bnd), 1);
for SurfaceIdx = 1:numel(HeadModel.bnd)
    Surface = HeadModel.bnd(SurfaceIdx);
    First = Surface.pos(Surface.tri(:, 1), :);
    Second = Surface.pos(Surface.tri(:, 2), :);
    Third = Surface.pos(Surface.tri(:, 3), :);
    Volumes(SurfaceIdx) = abs(sum(dot(First, cross(Second, Third, 2), 2))/6);
end
[~, ScalpIdx] = max(Volumes);
Configuration = [];
Configuration.method = 'interactive';
Configuration.elec = Electrodes;
Configuration.headshape = HeadModel.bnd(ScalpIdx);
Electrodes = ft_electroderealign(Configuration);
Electrodes.coordsys = 'mni';
Electrodes.unit = 'mm';
Electrodes.OriginalLabels = {EEG.chanlocs.labels}';
Electrodes.OriginalPositions = [[EEG.chanlocs.X]' [EEG.chanlocs.Y]' [EEG.chanlocs.Z]'];
save(Parameters.Source.AlignmentFile, 'Electrodes', 'HeadModelFile', 'Parameters')

end
