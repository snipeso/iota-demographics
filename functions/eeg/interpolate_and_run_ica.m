function [EEG, EpochsNoICA, Artefacts, InterpolatedArtefacts, ActualArtefacts, KeepTime] = ...
    interpolate_and_run_ica(EEG, Scoring, EpochLength, Artefacts, ActualArtefacts, ...
    Channels, EdgeChannels, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, ...
    MaxChannelsToInterpolate, MinTimeSleepCycles, KeepTime, ICACachePath, Refresh)
% Interpolate artefacts, rereference, and run whole-night ICA.

if ~Refresh && exist(ICACachePath, 'file')
    load(ICACachePath, 'EEG', 'EpochsNoICA', 'KeepTime', 'InterpolatedArtefacts', 'ActualArtefacts', 'Artefacts')
    return
end

I = tic;
[EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate);
Artefacts = remove_interpolated_from_artefacts(InterpolatedArtefacts, Artefacts, EEG.chanlocs, EdgeChannels);
[EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts] = average_reference( ...
    EEG, Artefacts, InterpolatedArtefacts, ActualArtefacts, Channels);
KeepTime.InterpolateArtefacts = toc(I);

J = tic;
[EEG, EpochsNoICA] = sprep.eeg.clean_whole_night_ica(EEG, Scoring, EpochLength, ...
    Artefacts, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, MinTimeSleepCycles);
KeepTime.ICA = toc(J);

EEG.data = single(EEG.data);

save(ICACachePath, 'EEG', 'ICAArtefactTypes', 'Artefacts', 'InterpolatedArtefacts', ...
    'ActualArtefacts', 'EpochsNoICA', 'Scoring', 'EpochLength', 'KeepTime', '-v7.3')

end
