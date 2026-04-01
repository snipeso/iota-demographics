function [EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts] = average_reference( ...
    EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts, Channels)
% Apply average reference while restoring Cz and updating artefact matrices.

Artefacts(end+1, :) = false;
Artefacts(end, all(Artefacts(1:end-1, :), 1)) = true;
InterpolatedArtefacts(end+1, :) = false;
ActualArtefacts(end+1, :) = false;

EEG = select_eeg_channels(EEG, Channels.EEG, true);
EEG.data = EEG.data - mean(EEG.data, 1, 'omitnan');

end
