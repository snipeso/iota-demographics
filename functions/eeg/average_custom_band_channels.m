
function BandPowerByEpoch = average_custom_band_channels(PeriodicPower, FrequenciesPeriodic, MetadataRow, Top10Channels, BandLabels, Chanlocs)
% For each band, averages periodic power across the top 10 REM channels
% within the individual peak frequency range.

nBands = numel(BandLabels);
nEpochs = size(PeriodicPower, 2);
BandPowerByEpoch = nan(nEpochs, nBands);

for BandIdx = 1:nBands
    Frequency = MetadataRow.(['R_PeakFrequency_', BandLabels{BandIdx}]);
    Bandwidth = MetadataRow.(['R_PeakBandwidth_', BandLabels{BandIdx}])/2;

    if isnan(Frequency) & strcmp(BandLabels{BandIdx}, 'Sigma')
        Frequency = MetadataRow.(['N2_PeakFrequency_', BandLabels{BandIdx}]);
        Bandwidth = MetadataRow.(['N2_PeakBandwidth_', BandLabels{BandIdx}])/2;
    end

    if isnan(Frequency)
        continue
    end

    Range = Frequency + [-Bandwidth, Bandwidth];
    RangeIndexes = sort(dsearchn(FrequenciesPeriodic', Range(:)));
    ChannelLabels = Top10Channels(BandIdx, :);
    ChannelLabels(isnan(ChannelLabels)) = [];

    BandPowerByEpoch(:, BandIdx) = mean(mean(PeriodicPower(labels2indexes(ChannelLabels, Chanlocs), :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'), 1, 'omitnan');
end
end
