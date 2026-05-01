# scripts3_PreprocessingICA

<!-- What this stage does -->

## Inputs

<!-- Output of scripts2_PreprocessingBasic -->

## Outputs

<!-- What variables/files are produced -->

## How to run

Run `RunAll.m`. Scripts execute in this order:

1. `Step1_Preprocessing.m` — <!-- what it does -->
2. `Step2_ProcessData.m` — <!-- what it does -->
3. `Preprocess_ICA.m` — <!-- what it does -->

## Parameters

Shared parameters are in `icaPrepParameters.m`.

## Methods

### Preprocessing

For each recording, continuous bouts of NREM2–3 and REM sleep of at least 5 min were identified. From these, up to 30 min of data with the highest sigma (11–16 Hz) or iota (26–38 Hz) periodic power were selected for NREM and REM respectively, prioritising the 50% of epochs with above-median band power. Time-domain artefacts (large-amplitude, flat, disconnected, and muscle) were detected as in scripts2. Epochs with more than 10 artefactual channels were discarded; remaining bad channels were interpolated (maximum 10 per epoch) using spherical splines. The Cz channel was reconstructed and data were re-referenced to the common average.

### ICA

EEG was high-pass filtered at 2 Hz (stopband at 1 Hz) and notch-filtered at the dataset-specific line noise frequency (50 or 60 Hz) prior to ICA decomposition (extended infomax algorithm; EEGLAB `pop_runica()`). Components reflecting ocular, cardiac, and muscle activity were automatically identified and removed. The ICA unmixing matrix was then applied to the unfiltered data, so that the cleaned signal retained its original spectral characteristics.

### Spectral Parameterization

Spectral power was computed using Welch's method (window = 4 s, overlap = 50%) and smoothed (3-bin median, then 2-Hz mean). The aperiodic component was removed using specparam (`oscip.fit_fooof_multidimentional_matlab()`; frequency range = 5–45 Hz, peak width limits = 0.5–12 Hz). Outlier epochs were removed based on exponent deviation (threshold = 10 channels or more artefactual after FOOOF). Data were then segmented into non-overlapping 4 s epochs for downstream source localisation.

### Custom Band Detection

Per-recording frequency bands for sigma and iota were determined by identifying the dominant spectral peak in the periodic average spectrum within the default band (sigma: 11–16 Hz; iota: 26–38 Hz) and centering a ±1 Hz window around that peak. If no peak was found within the band, the default range was retained.

## Notes

<!-- ICA component inspection: plots are saved for human review -->
