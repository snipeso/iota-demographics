# scripts2_PreprocessingBasic

<!-- What this stage does -->

## Inputs

<!-- Output of scripts1_LoadingData: EEG + Scoring .mat files -->

## Outputs

<!-- What variables/files are produced -->

## How to run

Run `RunAll.m`. Scripts execute in this order:

1. `Prep1_DetectArtefacts.m` — <!-- what it does -->
2. `Prep1_Oscip.m` — <!-- what it does -->

## Parameters

Shared parameters are in `artiParameters.m`.

## Methods

### Preprocessing

Peripheral and non-EEG channels were removed, a reference Cz channel was added, artefactual data were set to NaN, and the signal was re-referenced to the common average.

### Artefact Detection

Time-domain artefacts were detected per channel per epoch in four categories. Large-amplitude artefacts were flagged when the signal exceeded ±1000 µV or changed by more than 100 µV between consecutive samples (padded by 1 s). Flat and disconnected channels were identified based on signal variance and correlation with neighbours. Muscle artefacts were detected by bandpass filtering in the 20–45 Hz range, smoothing with a 0.2 s mean window, and applying a double threshold: samples exceeding 100× the channel median were marked as bursts, and the surrounding region above 20× the median was also flagged. Artefact labels were resampled to scoring epoch resolution (20 or 30 s). Epochs in which more than 20 channels were artefactual were removed; channels artefactual in more than 50% of epochs were excluded.

### Spectral Power

Spectral power was computed per epoch using Welch's method (`pwelch()`; window = 4 s Hanning, overlap = 50%) at 200 Hz sampling rate, yielding a frequency resolution of 0.25 Hz. The power spectrum was smoothed prior to spectral parameterization using a 3-bin median filter followed by a 2-Hz mean filter.

### Spectral Parameterization

The aperiodic (1/f) component was separated from oscillatory peaks using the specparam algorithm (formerly FOOOF; Donoghue et al., 2020), implemented in MATLAB (`oscip.fit_fooof_multidimentional_matlab()`; frequency range = 2–45 Hz, peak width limits = 0.5–20 Hz). Epochs were excluded based on spectral quality criteria: model error > 0.15, R² < 0.95, aperiodic exponent outside 0.5–4.5, or aperiodic offset outside −1–5. Epochs with exponents deviating more than 0.6 standard deviations from the channel median, or with exponent–offset correlations deviating more than 10 z-scores from the expected relationship, were additionally flagged and excluded.

## Notes

<!-- Any caveats, known issues -->
