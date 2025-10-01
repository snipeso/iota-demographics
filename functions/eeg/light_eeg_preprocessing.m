function [EEG, Artefacts] = light_eeg_preprocessing(EEG, Artefacts, ChannelsToKeep, EpochLength)
% EEG data input is raw

EEG = eeg_checkset(EEG);
% remove peripheral channels (and remove Cz)
EEG = pop_select(EEG, 'channel', labels2indexes(ChannelsToKeep, EEG.chanlocs));

% add back Cz channel (which may or may not have already been in the recording)
EEG = add_cz(EEG);

if size(Artefacts, 1) == size(EEG.data, 1) -1
    Artefacts(end+1, :) = false;
end

% set artefacts to nan so they don't affect rereferencing
EEG = sprep.eeg.zero_artefacts(EEG, Artefacts, nan, EpochLength);

% rereference to average
EEG.data = EEG.data - mean(EEG.data, 1, 'omitnan');