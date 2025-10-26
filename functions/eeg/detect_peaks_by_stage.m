function Peaks = detect_peaks_by_stage(Power, Frequencies, Scoring, ...
    ScoringIndexes, MinEpochs, MedianSmoothSpan, MeanSmoothSpan, FittingFrequencyRange, MinPeakProminance, AdditionalParameters)
arguments
    Power % should be epoch x frequency
    Frequencies
    Scoring
    ScoringIndexes
    MinEpochs = 10;
    MedianSmoothSpan = 2;
    MeanSmoothSpan = 2;
    FittingFrequencyRange = [2 45];
    MinPeakProminance = .001;
    AdditionalParameters = [];
end

if isempty(AdditionalParameters)
    AdditionalParameters = struct();
    AdditionalParameters.peak_width_limits = [0.5 20];
    AdditionalParameters.min_peak_height = .01;
end

StagePower = oscip.utils.average_stages(Power, Scoring, ScoringIndexes, MinEpochs);

StagePower = oscip.smooth_spectrum_median(StagePower, Frequencies, MedianSmoothSpan);
StagePower = oscip.smooth_spectrum(StagePower, Frequencies, MeanSmoothSpan);
StagePower = oscip.utils.adjust_negatives_smoothed_power(StagePower);

Peaks = table();
for StageIdx = 1:numel(ScoringIndexes)
    [~, ~, FrequenciesPeriodic, ~, PeriodicPower]  = oscip.fit_fooof_matlab(...
        StagePower(StageIdx, :), Frequencies, FittingFrequencyRange, AdditionalParameters);
    [pks, locs, w, p] = findpeaks(PeriodicPower, FrequenciesPeriodic, 'MinPeakProminence', MinPeakProminance, 'WidthReference','halfheight');

    T = table();
    T.Stage = repmat(ScoringIndexes(StageIdx), numel(pks), 1);
    T.Frequency = locs';
    T.Amplitude = pks';
    T.Bandwidth = w';
    T.Prominance = p';

    Peaks = cat(1, Peaks, T);
end