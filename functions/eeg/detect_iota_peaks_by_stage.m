function IotaPeaks = detect_iota_peaks_by_stage(EpochPower, Frequencies, Scoring, ScoringIndexes, IotaBand, ExcludeHarmonics, MinEpochs)
arguments
    EpochPower
    Frequencies
    Scoring
    ScoringIndexes
    IotaBand = [25 40];
    ExcludeHarmonics = true;
    MinEpochs = 10; % 5 minutes of data
end

MedianSmoothSpan = 2;
MeanSmoothSpan = 2;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = [0.5 20];
AdditionalParameters.min_peak_height = .01;
FittingFrequencyRange = [2 45];
MinPeakProminance = .001;
HarmonicsRange = 0.25; % Hz; lower frequencies have to be within +/- this range to consider the target frequency a harmonic
HarmonicsMultiplier = 2;

nStages = numel(ScoringIndexes);

IotaPeaks = nan(nStages, 4);

StagePower = oscip.utils.average_stages(EpochPower, Scoring, ScoringIndexes, MinEpochs);
StagePower = squeeze(mean(StagePower, 1, 'omitnan'));

StagePower = oscip.smooth_spectrum_median(StagePower, Frequencies, MedianSmoothSpan);
StagePower = oscip.smooth_spectrum(StagePower, Frequencies, MeanSmoothSpan);

StagePower = oscip.utils.adjust_negatives_smoothed_power(StagePower);

for StageIdx = 1:nStages

    [Peak, isHarmonic] = oscip.detect.max_peak(squeeze(StagePower(StageIdx, :)), Frequencies, ...
        IotaBand, ExcludeHarmonics, FittingFrequencyRange, MinPeakProminance, ...
        HarmonicsRange, HarmonicsMultiplier, AdditionalParameters);
    IotaPeaks(StageIdx, :) = Peak;
end

