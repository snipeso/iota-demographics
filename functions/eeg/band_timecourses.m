function AverageBandPower = band_timecourses(Power, Frequencies, Chanlocs, Bands, Channels)

BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);

    BandPower = oscip.average.power_bands(Power, Bands, Frequencies);

    AverageBandPower = nan(nBands, size(BandPower, 2));
    for BandIdx = 1:nBands
        BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
        AverageBandPower(BandIdx, :) = mean(BandPower(BandChannels, :, BandIdx), 1, 'omitnan');
    end