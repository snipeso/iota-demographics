function EEG = select_eeg_channels(EEG, Channels, AddCz)
arguments
    EEG
    Channels
    AddCz = false;
end

EEG = eeg_checkset(EEG);

% remove peripheral channels (and remove Cz)
EEG = pop_select(EEG, 'channel', labels2indexes(Channels, EEG.chanlocs));

% restore Cz (this is done so that the script works both if Cz was already
% added back, or if it wasn't)
if AddCz
    EEG = add_cz(EEG);
end

EEG = eeg_checkset(EEG);