function EEGNew = downchannel_256_to_128(EEG, inChunks)
arguments
    EEG
    inChunks = true; % if computer doesn't have enough RAM, interpolate in 1h chuncks
end

nPoints = size(EEG.data, 2);

% normalize chanlocs so that they overlap
load('StandardChanlocs128.mat', 'StandardChanlocs')
Chanlocs128Norm = normalize_chanlocs_struct(StandardChanlocs, [75 17], [45 108], [108 55]); % these channels are [Oz, NAS], [T7, T8], [T8, 55]

Chanlocs256 = EEG.chanlocs;
Chanlocs256Norm =  normalize_chanlocs_struct(Chanlocs256, [126 31], [69 202], [202, 81]);

if inChunks
Starts = round(1:60*60*EEG.srate:nPoints+1);

if numel(Starts) <1
EEGNew = EEG;
EEGNew.data = [];
EEGNew = eeg_checkset(EEGNew);
return
elseif numel(Starts)==1
Starts = 1;
Ends = nPoints;
warning('Data is less than chunk length')
else
Ends = Starts(2:end)-1;
Starts(end) = [];
Ends(end) = nPoints;
end

else
    Starts = 1;
    Ends = nPoints;
end

EEGNew = EEG;
EEGNew.data = EEGNew.data(1:128, :); % only need first 128 slots

for StartIdx = 1:numel(Starts)
    disp(['Reducing channels in chunk ', num2str(StartIdx), '/',num2str(numel(Starts))])
    
    % get 1h of data
    EEGshort = EEG;
    EEGshort.data = EEG.data(:, Starts(StartIdx):Ends(StartIdx));
    EEGshort = eeg_checkset(EEGshort);
    EEGshort.chanlocs = Chanlocs256Norm; % give it normalized chanlocs

    % interpolate to 128 channels
    EEGshort = pop_interp(EEGshort, Chanlocs128Norm);

    % now it has 128 + 256 channels

    % remove any channels that are from the 256 set
    EEGshort = pop_select(EEGshort, 'channel', find(~contains({EEGshort.chanlocs.labels}, 'E')));

    % add chunk to new eeg structure
    EEGNew.data(:, Starts(StartIdx):Ends(StartIdx)) = EEGshort.data;
end

EEGNew.chanlocs = StandardChanlocs;
EEGNew = eeg_checkset(EEGNew);
