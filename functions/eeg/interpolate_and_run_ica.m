function [EEG, EpochsNoICA, Artefacts, InterpolatedArtefacts] = ...
    interpolate_and_run_ica(EEG, Scoring, EpochLength, Artefacts, ...
    Channels, EdgeChannels, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, ...
    MaxChannelsToInterpolate, MinTimeSleepCycles)
% Interpolate artefacts, rereference, and run whole-night ICA.

[EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate);
Artefacts = remove_interpolated_from_artefacts(InterpolatedArtefacts, Artefacts, EEG.chanlocs, EdgeChannels);

[EEG, Artefacts, InterpolatedArtefacts] = average_reference( ...
    EEG, Artefacts, InterpolatedArtefacts, Channels);

[EEG, EpochsNoICA] = sprep.eeg.clean_whole_night_ica(EEG, Scoring, EpochLength, ...
    Artefacts, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, MinTimeSleepCycles);

EEG.data = single(EEG.data);

end
