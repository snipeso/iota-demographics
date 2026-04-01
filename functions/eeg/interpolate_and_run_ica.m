function [EEG, EpochsNoICA, Artefacts, InterpolatedArtefacts, ActualArtefacts] = ...
    interpolate_and_run_ica(EEG, Scoring, EpochLength, Artefacts, ActualArtefacts, ...
    Channels, EdgeChannels, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, ...
    MaxChannelsToInterpolate, MinTimeSleepCycles, ICACachePath, Refresh)
% Interpolate artefacts, rereference, and run whole-night ICA.

if ~Refresh && exist(ICACachePath, 'file')
    load(ICACachePath, 'EEG', 'EpochsNoICA', 'InterpolatedArtefacts', 'ActualArtefacts', 'Artefacts')
    return
end

[EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate);
Artefacts = remove_interpolated_from_artefacts(InterpolatedArtefacts, Artefacts, EEG.chanlocs, EdgeChannels);
[EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts] = average_reference( ...
    EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts, Channels);

[EEG, EpochsNoICA] = sprep.eeg.clean_whole_night_ica(EEG, Scoring, EpochLength, ...
    Artefacts, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, MinTimeSleepCycles);

EEG.data = single(EEG.data);

save(ICACachePath, 'EEG', 'ICAArtefactTypes', 'Artefacts', 'InterpolatedArtefacts', ...
    'ActualArtefacts', 'EpochsNoICA', 'Scoring', 'EpochLength', '-v7.3')

end
