function  [EpochPower, Frequencies, SmoothPower, PeriodicPower, FrequenciesPeriodic, ...
    Exponents, Offsets, PeriodicPeaks,  Errors, RSquared, Scoring, Time, Artefacts] = ...
    calculate_spectral_power(EEG, EpochLength, Scoring, Time, Artefacts, Parameters)
% [...] = calculate_spectral_power(EEG, EpochLength, Scoring, Time, Artefacts, ActualArtefacts, InterpolatedArtefacts, Parameters, KeepTime) - Compute spectral power and separate periodic/aperiodic components
%
% DESCRIPTION: Calculates power spectral density using Welch's method, then applies
% FOOOF/specparam algorithm to separate periodic (oscillatory) and aperiodic (1/f)
% components. Core function for spectral analysis in all processing pipelines.
%
% INPUTS:
%   EEG - EEGLAB structure with preprocessed EEG data
%   EpochLength - numeric, epoch duration in seconds
%   Scoring - array, sleep stage scores for each epoch
%   Time - array, timestamp for each epoch
%   Artefacts - logical matrix, artifact markers [channels x epochs]
%   ActualArtefacts - logical matrix, final artifact decisions
%   InterpolatedArtefacts - logical matrix, interpolated channel markers
%   Parameters - struct, analysis parameters including FOOOF settings
%   KeepTime - struct, timing information
%
% OUTPUTS:
%   EpochPower - matrix, raw power spectral density [channels x frequencies x epochs]
%   Frequencies - array, frequency bins for power spectra
%   SmoothPower - matrix, aperiodic-corrected power spectra
%   PeriodicPower - matrix, periodic component only
%   FrequenciesPeriodic - array, frequency bins for periodic component
%   Exponents - matrix, 1/f slope estimates [channels x epochs]
%   Offsets - matrix, 1/f intercept estimates [channels x epochs]
%   PeriodicPeaks - cell array, detected spectral peaks
%   Errors - matrix, FOOOF model fit errors
%   RSquared - matrix, FOOOF model fit quality (R²)
%   Scoring - array, updated sleep stage scores
%   Time - array, updated timestamps
%   Artefacts - logical matrix, updated artifact markers
%   ActualArtefacts - logical matrix, updated final artifacts
%   InterpolatedArtefacts - logical matrix, updated interpolation markers
%   KeepTime - struct, updated timing information
%
% from iota-demographics, by Sophia Snipes, 2025

arguments
    EEG = [];
    EpochLength = [];
    Scoring = [];
    Time = [];
    Artefacts = [];
    Parameters = [];
end

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

% calculate power
[EpochPower, Frequencies] = oscip.compute_power_on_epochs(EEG.data, ...
    EEG.srate, EpochLength, Parameters.Welch.WindowLength,  Parameters.Welch.Overlap, false);

% check if scoring has different number of epochs than actual EEG
[Scoring, nExtra] = oscip.utils.fix_off_by_one_scoring(Scoring, size(EpochPower, 2), 2);

if nExtra>0
    Time(:, end+nExtra) = Time(end)+Time(2);
    Artefacts(:, end+nExtra) = true;
elseif nExtra<0
    Time = Time(1:end+nExtra);
    Artefacts = Artefacts(:, 1:end+nExtra);
end


if all(isnan(Scoring))
    SmoothPower =  [];
    PeriodicPower= [];
    FrequenciesPeriodic = [];
    Exponents = [];
    Offsets = [];
    PeriodicPeaks = [];
    Errors = [];
    RSquared = [];
    Scoring = [];
    Time = [];
    Artefacts= [];
    disp('Skipping ')
    return
end

% smooth signal so FOOOF works more smoothly
SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan); % this also jumps over quick spikes in the power spectrum from small types of line noise
SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth, since it needs to fit fewer gaussians

% run specparam
[Exponents, Offsets, FrequenciesPeriodic, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
    = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, Parameters.FOOOF.FrequencyRange, AdditionalParameters);

% turn everything to singles
EpochPower = single(EpochPower);
SmoothPower = single(SmoothPower);
PeriodicPower = single(PeriodicPower);
Exponents = single(Exponents);
Offsets = single(Offsets);
PeriodicPeaks = single(PeriodicPeaks);
Errors = single(Errors);
RSquared = single(RSquared);


