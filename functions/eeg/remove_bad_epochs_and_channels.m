function Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, MaxChannelsToInterpolate, MinEpochs)

disp('Light preprocessing of EEG')
% remove all of channel if there's not enough clean data
Artefacts(sum(~Artefacts, 2)<MinEpochs, :) = true;

% identify epochs where channels don't have enough clean neighbors
Artefacts = sprep.adjust_artefacts_for_holes(Artefacts, Chanlocs);

% remove epochs without enough channels
Artefacts(:, sum(Artefacts, 1)>MaxChannelsToInterpolate) = true;