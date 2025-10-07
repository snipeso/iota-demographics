clear
clc
close all


Parameters = twinParameters();
Paths = Parameters.Paths;

Source = Paths.assembled;
Destination = Paths.specparam;

ParametersFOOOF = Parameters.FOOOF;
MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinChannelData;
EpochLength = Parameters.EpochLength;
MinEpochs = MinTime*60/EpochLength;

MinGapTime = Parameters.MinGap;
MinGapEpochs = MinGapTime*60/EpochLength;

Files = oscip.compute_power

for FileIdx = 1:numel(Files)

    AdditionalParameters = struct();
    AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

    SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan); % this also jumps over quick spikes in the power spectrum from small types of line noise
    SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth, since it needs to fit fewer gaussians

    [Exponents, Offsets, FrequenciesPeriodic, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
        = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, Parameters.FOOOF.FrequencyRange, AdditionalParameters);

    %%% detect artefacts
    [ActualArtefacts, AllArtefacts, ArtefactLabels] = specparam_artefact_detection( ...
        Exponents, Offsets,  Errors, RSquared, ParametersFOOOF);

    Artefacts = remove_bad_epochs_and_channels(ActualArtefacts, Chanlocs, MaxChannelsToInterpolate, MinEpochs, MinGapEpochs);

    diagnostic_plots(PeriodicPower, FrequenciesPeriodic, Time, EpochLength, ...
        Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, ...
        AllArtefacts, ArtefactLabels, File, Destination)

end