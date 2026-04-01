function Artefacts = remove_interpolated_from_artefacts(InterpolatedArtefacts, Artefacts, Chanlocs, EdgeChannels)
% Ignore interpolated channels when counting final artefacts, except edges.

InterpolatedArtefacts(labels2indexes(EdgeChannels, Chanlocs), :) = false;
Artefacts(InterpolatedArtefacts) = false;

end
