function ParcelPower = sourceloc_parcel_power(EpochPower, Frequencies, ...
    ParcelIndex, ParcelLabels, Geometry, CustomBands, MetadataRow, ...
    OriginalEpochs, CleanMinutes, Parameters)
% Average linear source spectra within parcels before fitting the stage mean.
% PeriodicPower is the oscip log10-spectrum minus its aperiodic fit.

arguments
    EpochPower
    Frequencies
    ParcelIndex
    ParcelLabels
    Geometry
    CustomBands
    MetadataRow
    OriginalEpochs
    CleanMinutes
    Parameters
end

nParcels = numel(ParcelLabels);
nEpochs = size(EpochPower, 2);
nFrequencies = numel(Frequencies);
ParcelEpochPower = nan(nParcels, nEpochs, nFrequencies);
SourceCounts = zeros(nParcels, 1);
ExcludedParcels = contains(string(ParcelLabels(:)), ...
    Parameters.Source.ExcludedParcelLabels, 'IgnoreCase', true);
ParcelIndex(ismember(ParcelIndex, find(ExcludedParcels))) = 0;
Geometry.ParcelIndex = ParcelIndex;

for ParcelIdx = 1:nParcels
    if ExcludedParcels(ParcelIdx)
        continue
    end
    SourceIndexes = ParcelIndex(:)==ParcelIdx;
    if ~any(SourceIndexes)
        continue
    end
    SourceCounts(ParcelIdx) = sum(any(isfinite(EpochPower(SourceIndexes, :, :)), [2 3]));
    ParcelEpochPower(ParcelIdx, :, :) = mean(double(EpochPower(SourceIndexes, :, :)), 1, 'omitnan');
end

% Retain unsmoothed mean power; apply the same smoothers as scripts4.
MeanPower = reshape(mean(ParcelEpochPower, 2, 'omitnan'), nParcels, nFrequencies);
SmoothPower = oscip.smooth_spectrum_median(MeanPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan);
SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan);
SmoothPower = oscip.utils.adjust_negatives_smoothed_power(SmoothPower);
FrequenciesPeriodic = oscip.utils.expected_fooof_frequencies(Frequencies, Parameters.FOOOF.FrequencyRange);
PeriodicPower = nan(nParcels, numel(FrequenciesPeriodic));
Exponents = nan(nParcels, 1);
Offsets = nan(nParcels, 1);
FitErrors = nan(nParcels, 1);
RSquared = nan(nParcels, 1);
PeriodicPeaks = cell(nParcels, 1);

for ParcelIdx = 1:nParcels
    if ExcludedParcels(ParcelIdx)
        continue
    end
    [Exponents(ParcelIdx), Offsets(ParcelIdx), FrequenciesPeriodic, PeriodicPeaks{ParcelIdx}, ...
        PeriodicPower(ParcelIdx, :), FitErrors(ParcelIdx), RSquared(ParcelIdx)] = ...
        oscip.fit_fooof_matlab(SmoothPower(ParcelIdx, :), Frequencies, ...
        Parameters.FOOOF.FrequencyRange, struct('peak_width_limits', Parameters.FOOOF.peak_width_limits));
end

BandLabels = fieldnames(CustomBands);
Bands = CustomBands;
% A band outside the fitted spectrum cannot be measured in full.
for BandIdx = 1:numel(BandLabels)
    Band = Bands.(BandLabels{BandIdx});
    if any(~isfinite(Band)) || Band(1)<min(FrequenciesPeriodic) || Band(2)>max(FrequenciesPeriodic) || Band(2)<=Band(1)
        Bands.(BandLabels{BandIdx}) = [nan nan];
    end
end
CustomPeriodicPower = reshape(oscip.average.power_bands( ...
    reshape(PeriodicPower, nParcels, 1, []), Bands, FrequenciesPeriodic), nParcels, numel(BandLabels));
FitValid = isfinite(Exponents) & isfinite(Offsets) & SourceCounts>0;
CustomPeriodicPower(~FitValid, :) = nan;

Metadata = repmat(MetadataRow, nParcels, 1);
Metadata.ParcelIndex = (1:nParcels)';
Metadata.Parcel = string(ParcelLabels(:));
Metadata.SourceCount = SourceCounts;
Metadata.CleanStageMinutes = repmat(CleanMinutes, nParcels, 1);
Metadata.SleepStage = repmat(string(Parameters.SleepStage), nParcels, 1);
Metadata.ProcessingLabel = repmat(string(Parameters.ProcessingLabel), nParcels, 1);
StagePrefix = [Parameters.SleepStage '_'];
Metadata.([StagePrefix 'Exponent']) = Exponents;
Metadata.([StagePrefix 'Offset']) = Offsets;
Metadata.([StagePrefix 'FitError']) = FitErrors;
Metadata.([StagePrefix 'FitRSquared']) = RSquared;
Metadata.([StagePrefix 'FitValid']) = FitValid;
Metadata.([StagePrefix 'FitQualityPass']) = FitValid & FitErrors<=Parameters.FOOOF.MaxError & RSquared>=Parameters.FOOOF.MinRSquared;
for BandIdx = 1:numel(BandLabels)
    BandLabel = BandLabels{BandIdx};
    Metadata.([StagePrefix 'CustomPeriodicPower_', BandLabel]) = CustomPeriodicPower(:, BandIdx);
    Band = Bands.(BandLabel);
    Metadata.([StagePrefix 'CustomBandLower_', BandLabel]) = repmat(Band(1), nParcels, 1);
    Metadata.([StagePrefix 'CustomBandUpper_', BandLabel]) = repmat(Band(2), nParcels, 1);
end

ParcelPower = struct();
ParcelPower.Metadata = Metadata;
ParcelPower.RecordingMetadata = MetadataRow;
ParcelPower.MeanPower = MeanPower;
ParcelPower.PeriodicPower = PeriodicPower;
ParcelPower.PeriodicPeaks = PeriodicPeaks;
ParcelPower.Frequencies = Frequencies;
ParcelPower.FrequenciesPeriodic = FrequenciesPeriodic;
ParcelPower.CustomBands = Bands;
ParcelPower.CustomPeriodicPower = CustomPeriodicPower;
ParcelPower.BandLabels = BandLabels;
ParcelPower.ParcelLabels = ParcelLabels;
ParcelPower.ParcelIndex = ParcelIndex;
ParcelPower.Geometry = Geometry;
ParcelPower.Parameters = Parameters;
ParcelPower.FitParameters = Parameters.FOOOF;
ParcelPower.OriginalEpochs = OriginalEpochs;
end
