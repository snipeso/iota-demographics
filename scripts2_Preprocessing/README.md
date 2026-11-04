# scripts2_PreprocessingBasic

Whole-night time-domain artefact detection and spectral parameterisation (specparam/FOOOF). This is the "fast" preprocessing path used by the demographics analyses — no ICA, every epoch kept where possible, so we can keep many recordings and still trust stage averages.

## Inputs

Per-recording `.mat` files from `scripts1_LoadingData`, located at
`<Core>/Preprocessed/Specparam/MAT/<Dataset>/`, each containing `EEG`, `Scoring`, `Time`, `Chanlocs`.

## Outputs

Two stages, written to two folders:

`<Core>/Final/Artefacts/<Dataset>/` — one file per recording with:
- `AllArtefacts` — `nChannels × nEpochs × nArtefactTypes` boolean array
- `Artefacts` — `nChannels × nEpochs` merged boolean array
- `ArtefactLabels` — names of the artefact channels (e.g. `Muscle`, `Big`, `Flat`, `Unplugged`)
- `Scoring`, `ScoringIndexes`, `ScoringLabels`, `Time`, `Chanlocs`, `EpochLength`
- Diagnostic PNGs (artefact timecourse + topography of artefact density)

`<Core>/Processed/Specparam/<Dataset>/` — one file per recording with:
- `EpochPower`, `Frequencies` — Welch power spectra per channel/epoch
- `SmoothPower` — after 3-bin median + 2-Hz mean filtering
- `PeriodicPower`, `FrequenciesPeriodic` — aperiodic-removed spectra
- `Exponents`, `Offsets`, `PeriodicPeaks`, `Errors`, `RSquared` — specparam outputs
- Final `Artefacts` (with spectral artefact additions)
- `Scoring`, `Time`, `Chanlocs`, `EpochLength`

## How to run

`RunAll.m` adds the required paths to EEGLAB / chART / sleep-prep / Matcycle / oscip and then runs:

1. `Prep1_DetectArtefacts.m` — time-domain artefacts (`automatically_detect_artefacts`) on each recording in the selected lab (`Lab = 'KISPI' | 'NIN' | 'SMART'` near the top of the script). Removes non-EEG channels first, saves the artefact arrays and diagnostic plots.
2. `Prep1_Oscip.m` — loads matching EEG and artefact files, light preprocessing (`light_eeg_preprocessing`), computes Welch power spectra and specparam fits (`calculate_spectral_power`), adds spectral artefact criteria (`specparam_artefact_detection`), and applies the `remove_bad_epochs_and_channels` mask (too many bad channels in an epoch → toss epoch; too many bad epochs on a channel → toss channel).

Both scripts loop over every recording in the selected lab and skip already-processed files unless `Refresh = true`.

## Parameters

`artiParameters.m` (takes a `Lab` argument) extends `commonParameters.m` with:
- Per-lab data paths (`UncleanEEG`, `Artefacts`, `Processed`).
- Welch (4 s window, 50% overlap) and FOOOF settings (frequency range 2–45 Hz, peak width 0.5–20 Hz, max error 0.15, min R² 0.95, exponent range 0.5–4.5, offset range −1–5).
- Thresholds: `MaxChannelsToInterpolate = 20`, `MinChannelData = 30` min, `MinGap = 1` min, `MinStageData = 5` min.
- Bands: Delta 0.5–4, Theta 4–8, Alpha 8–12, Sigma 12–16, Beta 16–25, Iota 25–37, Gamma 37–45.

## Methods

### Artefact Detection

Non-EEG channels are removed first so they cannot influence interpolation. `automatically_detect_artefacts` flags four categories per channel per epoch:
- **Big** — signal exceeds ±1000 µV or step > 100 µV between samples (padded by 1 s).
- **Flat / Unplugged** — low variance or low correlation with neighbours.
- **Muscle** — 20–45 Hz bandpass + 0.2 s smoothing, double threshold (100× / 20× channel median).

Per-recording artefact summaries are saved as a removed-data diagnostic plot and a topography of artefact density.

### Spectral Power

Welch's method (`pwelch`, 4 s Hanning window, 50% overlap) on cleaned EEG yields 0.25 Hz frequency resolution. Spectra are smoothed with a 3-bin median filter then a 2-Hz mean filter prior to FOOOF.

### Spectral Parameterisation

Aperiodic (1/f) and periodic components are separated with `oscip.fit_fooof_multidimentional_matlab` (frequency range 2–45 Hz, peak width 0.5–20 Hz). Epochs are rejected if model error > 0.15, R² < 0.95, exponent outside 0.5–4.5, offset outside −1–5, exponent more than 0.6 SD from the channel median, or if the exponent–offset residual is more than 10 z-scores from the expected correlation line (`specparam_artefact_detection`).

### Epoch / Channel Pruning

`remove_bad_epochs_and_channels` tosses epochs with more than `MaxChannelsToInterpolate` bad channels and channels that are bad in more than half of epochs, after the full artefact set is merged.

## Notes

- The "Lab" variable in both scripts is set by uncommenting one of three lines at the top. There is no command-line interface — edit the script.
- Providence data uses 60 Hz line noise — handled per dataset via `Parameters.LineNoise.(Dataset)`.
- `Prep1_Oscip.m` currently has temporary filtering (`Files(~contains(Files, '249')) = []`, `Files(~contains(Files, 'Session1')) = []`) — remove these before running on the full dataset.
- The `untitled.m` file in this folder is scratch and not part of the pipeline.
