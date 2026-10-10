function ParcelPower = sourceloc_parcel_power(SourcePower, Parameters)
% Average linear source spectra within parcels before fitting the REM mean.
% PeriodicPower is the oscip log10-spectrum minus its aperiodic fit.

arguments
    SourcePower
    Parameters
end

nParcels = numel(SourcePower.ParcelLabels);
nEpochs = size(SourcePower.EpochPower, 2);
nFrequencies = numel(SourcePower.Frequencies);
ParcelEpochPower = nan(nParcels, nEpochs, nFrequencies);
SourceCounts = zeros(nParcels, 1);

for ParcelIdx = 1:nParcels
    SourceIndexes = SourcePower.ParcelIndex(:)==ParcelIdx;
    if isfield(SourcePower, 'ValidSources')
        SourceIndexes = SourceIndexes & SourcePower.ValidSources(:);
    end
    SourceCounts(ParcelIdx) = sum(SourceIndexes);
    if ~any(SourceIndexes)
        continue
    end
    ParcelEpochPower(ParcelIdx, :, :) = mean(double(SourcePower.EpochPower(SourceIndexes, :, :)), 1, 'omitnan');
end

% Retain unsmoothed mean power; apply the same smoothers as scripts4.
MeanPower = reshape(mean(ParcelEpochPower, 2, 'omitnan'), nParcels, nFrequencies);
SmoothPower = oscip.smooth_spectrum_median(MeanPower, SourcePower.Frequencies, Parameters.FOOOF.MedianSmoothSpan);
SmoothPower = oscip.smooth_spectrum(SmoothPower, SourcePower.Frequencies, Parameters.FOOOF.MeanSmoothSpan);
SmoothPower = oscip.utils.adjust_negatives_smoothed_power(SmoothPower);
FrequenciesPeriodic = oscip.utils.expected_fooof_frequencies(SourcePower.Frequencies, Parameters.FOOOF.FrequencyRange);
PeriodicPower = nan(nParcels, numel(FrequenciesPeriodic));
Exponents = nan(nParcels, 1);
Offsets = nan(nParcels, 1);
Errors = nan(nParcels, 1);
RSquared = nan(nParcels, 1);
PeriodicPeaks = cell(nParcels, 1);

for ParcelIdx = 1:nParcels
    [Exponents(ParcelIdx), Offsets(ParcelIdx), FrequenciesPeriodic, PeriodicPeaks{ParcelIdx}, ...
        PeriodicPower(ParcelIdx, :), Errors(ParcelIdx), RSquared(ParcelIdx)] = ...
        oscip.fit_fooof_matlab(SmoothPower(ParcelIdx, :), SourcePower.Frequencies, ...
        Parameters.FOOOF.FrequencyRange, struct('peak_width_limits', Parameters.FOOOF.peak_width_limits));
end

BandLabels = fieldnames(SourcePower.CustomBands);
Bands = SourcePower.CustomBands;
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

Metadata = repmat(SourcePower.Metadata, nParcels, 1);
Metadata.ParcelIndex = (1:nParcels)';
Metadata.Parcel = string(SourcePower.ParcelLabels(:));
Metadata.SourceCount = SourceCounts;
Metadata.CleanREMMinutes = repmat(SourcePower.CleanMinutes, nParcels, 1);
Metadata.ProcessingLabel = repmat(string(Parameters.ProcessingLabel), nParcels, 1);
Metadata.R_Exponent = Exponents;
Metadata.R_Offset = Offsets;
Metadata.R_FitError = Errors;
Metadata.R_FitRSquared = RSquared;
Metadata.R_FitValid = FitValid;
Metadata.R_FitQualityPass = FitValid & Errors<=Parameters.FOOOF.MaxError & RSquared>=Parameters.FOOOF.MinRSquared;
for BandIdx = 1:numel(BandLabels)
    BandLabel = BandLabels{BandIdx};
    Metadata.(['R_CustomPeriodicPower_', BandLabel]) = CustomPeriodicPower(:, BandIdx);
    Band = Bands.(BandLabel);
    Metadata.(['R_CustomBandLower_', BandLabel]) = repmat(Band(1), nParcels, 1);
    Metadata.(['R_CustomBandUpper_', BandLabel]) = repmat(Band(2), nParcels, 1);
end

ParcelPower = struct();
ParcelPower.Metadata = Metadata;
ParcelPower.RecordingMetadata = SourcePower.Metadata;
ParcelPower.MeanPower = MeanPower;
ParcelPower.PeriodicPower = PeriodicPower;
ParcelPower.PeriodicPeaks = PeriodicPeaks;
ParcelPower.Frequencies = SourcePower.Frequencies;
ParcelPower.FrequenciesPeriodic = FrequenciesPeriodic;
ParcelPower.CustomBands = Bands;
ParcelPower.CustomPeriodicPower = CustomPeriodicPower;
ParcelPower.BandLabels = BandLabels;
ParcelPower.ParcelLabels = SourcePower.ParcelLabels;
ParcelPower.Geometry = SourcePower.Geometry;
ParcelPower.Parameters = SourcePower.Parameters;
ParcelPower.FitParameters = Parameters.FOOOF;
ParcelPower.OriginalEpochs = SourcePower.OriginalEpochs;
if isfield(SourcePower, 'SelectionID')
    ParcelPower.SelectionID = SourcePower.SelectionID;
end
end
