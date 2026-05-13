function Bursts = burst_detection(EEG, NarrowbandRanges, CriteriaSet, KeepPoints)

EEGNarrowbands = cycy.filter_eeg_narrowbands(EEG, NarrowbandRanges);

if exist("KeepPoints", 'var')
    Bursts = cycy.detect_bursts_all_channels(EEG, EEGNarrowbands, NarrowbandRanges, ...
        CriteriaSet, false, KeepPoints);
else
    Bursts = cycy.detect_bursts_all_channels(EEG, EEGNarrowbands, NarrowbandRanges, ...
        CriteriaSet, false);
end
