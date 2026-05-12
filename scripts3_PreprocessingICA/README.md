# scripts3_PreprocessingICA

ICA-based deep cleaning for source-localisation. For each recording, this stage carefully prepares short subsets of NREM and REM with the highest sigma/iota power, runs ICA, removes ocular/cardiac/muscle components, and re-fits specparam on the cleaned data. The output is a small but very clean per-recording dataset suitable for source modelling — distinct from the whole-night specparam files produced by `scripts2`.

## Inputs

- `Preprocessed/Specparam/MAT/<Dataset>/<File>.mat` — unfiltered EEG from `scripts1_LoadingData`.
- `Processed/QuickOscip_thresholds/<Dataset>/<File>.mat` — per-recording periodic power and chanlocs (used to rank participants by amplitude and to pick the cleanest NREM/REM epochs).
- `Cache/PeriodicParameters.mat` — `Metadata` table listing the recordings to process, ordered by iota amplitude.

## Outputs

`Preprocessed/ICASources/<File>.mat` (after Step 1):
- `NREMEEG`, `REMEEG` — EEGLAB structures, line-filtered, high-pass filtered at 2 Hz, ICA-cleaned, interpolated where needed, restricted to `Channels.SourceLocChannels` (128 minus non-EEG, channels 17, 48, 119).
- `Info` — table with `minNREM`, `minREM`, `InterpolatedArtefactsNREM`, `InterpolatedArtefactsREM`.

`Final/SourceLoc_119ch/<File>.mat` (after Step 2), one file each for NREM and REM (renamed with `_Sources_N2` / `_Sources_REM`):
- `Data` — FieldTrip-format epoched data (4 s non-overlapping windows).
- `Sigma`, `Iota` — recording-specific frequency band (default ±1 Hz around the peak in the periodic average spectrum, falls back to defaults `[11 16]` / `[26 38]` if no peak).
- `Exponents`, `Offsets`, `PeriodicPower`, `FrequenciesPeriodic`, `Chanlocs`.
- Diagnostic PNG: NREM/REM spectra + sigma and iota topographies.

The standalone `Preprocess_ICA.m` script is an alternative whole-night ICA path that writes to `Preprocessed/ICASources/<Dataset>/` and produces a single cleaned EEG per recording (rather than NREM/REM subsets).

## How to run

`RunAll.m` runs:
1. `Step1_Preprocessing.m` — pick NREM2-3 and REM bouts of at least 5 min, keep up to 30 min of the cleanest epochs above the median sigma/iota power, interpolate up to 10 channels per epoch, run ICA on a 2 Hz high-passed copy, apply the unmixing matrix to the unfiltered data, and save NREM/REM cleaned EEG.
2. `Step2_ProcessData.m` — for each cleaned recording, re-run specparam over 5–45 Hz (peak width 0.5–12 Hz), drop outlier exponent epochs, find the participant-specific sigma and iota bands, chop into 4 s epochs, save as FieldTrip data + diagnostics.

Both scripts have `Lab = 'KISPI'` / `'NIN'` set near the top — edit the script to switch.

`Preprocess_ICA.m` is *not* invoked by `RunAll.m` — it's a parallel whole-night cleaning script for cases that don't need NREM/REM-only subsets.

## Parameters

`icaPrepParameters.m` (takes a `Lab` argument) extends `commonParameters.m`:
- `Channels.SourceLocChannels` — 128-channel layout minus `notEEG` + channels 17, 48, 119 (excluded from Elena's source model).
- `MinChannelData = 30` min, `MinGap = 1` min, `MaxChannelsToInterpolate = 20`.

Step-specific parameters are set at the top of each script:
- `MinTimeWindow = 5` min, `MaxTimeWindow = 30` min (Step 1).
- `MaxChannelsToInterpolate = 10` (Step 1, tighter than the whole-night pipeline).
- `CleanChannelProportion = 0.5` — channels bad in more than half of epochs are dropped.
- `HighPassFilter = 2` Hz, stopband 1 Hz.
- Step 2: FOOOF `FrequencyRange = [5 45]`, `peak_width_limits = [0.5 12]`, `Bandwidth = 1` Hz (custom-band half-width), `WindowLength = 4` s.

## Methods

### Subset selection (Step 1)

Continuous NREM2-3 and REM bouts of ≥ 5 min are identified. Within each, the 50% of epochs with above-median periodic sigma (NREM) or iota (REM) power across core EEG channels are kept; from those, the cleanest up-to-30 min are selected as the ICA input. Epochs with more than 10 artefactual channels are excluded; channels bad in more than 50% of remaining epochs are excluded; up to 10 channels per epoch are interpolated.

### ICA (Step 1)

Data are line-filtered at the dataset's line noise frequency (50 or 60 Hz) and high-pass filtered at 2 Hz (stopband 1 Hz) before ICA decomposition (extended infomax, EEGLAB `pop_runica`). Eye, heart, and muscle components are identified and removed (`sprep.eeg.remove_ica_artefacts`). The ICA unmixing matrix is then applied to the unfiltered data, preserving the original spectral content. Cz is reconstructed and the signal is re-referenced to the common average.

### Per-recording band detection (Step 2)

Specparam is re-fit on the cleaned NREM/REM data over 5–45 Hz with peak width 0.5–12 Hz. The dominant peak in the periodic average spectrum is found within the default sigma (11–16 Hz) and iota (26–38 Hz) bands; a ±1 Hz window is centred on it. If no peak is found, the default range is used.

### Epoching (Step 2)

Cleaned NREM and REM data are segmented into non-overlapping 4 s epochs for downstream source localisation, converted to FieldTrip format, and saved.

## Notes

- `Step1_Preprocessing` is gated on the `Cache/PeriodicParameters.mat` ranking table — re-generate it before running this stage on a new dataset.
- ICA component classification depends on the ICLabel-style logic inside `sprep.eeg.remove_ica_artefacts`. Plots of the cleaning result are not currently auto-saved by Step 1; the diagnostic figures come from Step 2.
- `Sandbox.m`, `Template.m`, `untitled2.m`, `n3.mat` are scratch and not part of the pipeline.
