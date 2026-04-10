function AverageBandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, Bands, ScoringLabels, MetadataRow )

BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);

    CustomBands = oscip.utils.bandtable2struct(MetadataRow, Bands, ScoringLabels, []);
    BandPower = oscip.average.power_bands(PeriodicPower, CustomBands(REMStageIdx), FrequenciesPeriodic);

    AverageBandPower = nan(nBands, size(BandPower, 2));
    for BandIdx = 1:nBands
        BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
        AverageBandPower(BandIdx, :) = mean(BandPower(BandChannels, :, BandIdx), 1, 'omitnan');
    end