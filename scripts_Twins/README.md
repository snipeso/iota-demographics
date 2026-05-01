# scripts_Twins

<!-- What this stage does: twin-specific analyses, genetic component of iota -->

## Inputs

<!-- Where twin data comes from, format -->

## Outputs

<!-- What variables/files are produced -->

## How to run

Scripts run in this order:

1. `Prep1_AssembleData.m` — <!-- what it does -->
2. `Prep2_Oscip.m` — <!-- what it does -->
3. `Analysis1_Twins.m` — assembles peak metadata and topographies for all twin pairs
4. `Figure7_Twins.m` — produces twin reliability figures
5. `Stats_Twins.m` — heritability statistics

## Parameters

Shared parameters are in `twinParameters.m`.

## Methods

### Preprocessing

Pre-computed power spectra and sleep hypnograms were loaded for each twin from the Bern dataset. Epochs were scored in 30 s epochs (N3 = −3, N2 = −2, N1 = −1, wake = 0, REM = 1). Edge and non-EEG channels were removed (channels 20, 22, 29, 34, 44, 49, 52, 56, 59, 60). Power spectra were smoothed using a 3-bin median filter followed by a 2-Hz mean filter, and the aperiodic component was estimated using specparam (`oscip.fit_fooof_multidimentional_matlab()`; frequency range = 2–45 Hz, peak width limits = 0.5–20 Hz). Epochs were excluded if the model error exceeded 0.15 or R² fell below 0.95, or if the aperiodic exponent or offset fell outside expected ranges (exponents: 0.5–4.0, offsets: −1–5). Recordings with fewer than 30 min of clean data or gaps shorter than 1 min were excluded. Up to 20 channels per epoch were interpolated; epochs exceeding this threshold were removed.

### Peak Detection

Iota peaks were detected from stage-averaged periodic spectra using the same procedure as scripts4_Analysis (minimum peak prominence = 0.02, minimum peak distance = 1 Hz; `oscip.detect.peaks_by_band_by_stage()`). Each peak was characterised by its frequency (Hz), amplitude (periodic power units), and bandwidth (Hz). Topographies of periodic power were computed at each recording's individual peak frequency using a window of ±(peak bandwidth / 2) Hz.

### Statistics

Genetic contributions to REM iota peak frequency, amplitude, and bandwidth were estimated using Falconer's ACE model (`falconers()`). Within-pair correlations were computed separately for monozygotic (MZ) and dizygotic (DZ) twin pairs; heritability (the additive genetic component, A) was estimated as 2 × (r_MZ − r_DZ). The proportion of twin pairs with iota peaks within 2 Hz of each other was compared between MZ and DZ pairs.

## Notes

<!-- Dataset specifics (Bern twins), coordination with AM -->
