# scripts_Twins

Twin-specific analyses for the iota demographics paper. Uses the Bern twin dataset (already power-spectra-preprocessed externally) to estimate the heritability of REM iota peak frequency, amplitude, and bandwidth, and to check within-pair topographic and spectral similarity.

The pipeline is parallel to the main `scripts2` → `scripts4` flow but operates on pre-computed power spectra rather than raw EEG.

## Inputs

Source data lives on Alexandria outside this repo (`Z:\LSM - F\Twins`):
- `Raw/spectra/<pID>_<n>_avREF.mat` — per-recording power spectra (`spec`, `f`) at 30 s epoch resolution, average-referenced.
- `Raw/stages/<pID>_…mat` — `stageData` struct with manually scored stages, epoch length, and sample rate (Bern format: 0 W, 1 N1, 2 N2, 3 N3, 4 N3, 5 REM).
- `Metadata/filelist_Twins.xls` — twin pair table (`ID1`, `ID2`, zygosity).
- `Metadata/chanLocs.mat` — channel locations for the Bern 60-channel cap.

## Outputs

`Raw/assembled/<pID>.mat` (after `Prep1_AssembleData`):
- `EpochPower` (`Ch × Epoch × Freq`), `Scoring`, `Time`, `Frequencies`, `Chanlocs` in the project's standard format.

`Processed/Specparam/<pID>.mat` (after `Prep2_Oscip`):
- Specparam outputs (`Exponents`, `Offsets`, `FrequenciesPeriodic`, `PeriodicPeaks`, `PeriodicPower`, `Errors`, `RSquared`), final `Artefacts`, `Scoring`, `EpochLength`, `Chanlocs`.

`Cache/` (after `Analysis1_Twins`):
- `TwinSpecparam.csv` / `TwinSpecparam.mat` — peak metadata per recording.
- `TwinData.mat` — `MetadataStruct` (Twin1 / Twin2 tables joined by pair), `PeriodicTopographies`, `StandardTopographies`, `Spectra`, `FrequenciesPeriodic`, `Chanlocs`, `BandLabels`, `ScoringLabels`, `ScoringIndexes`.

`Results/Stats/` (after `Methods1_Data`, `Stats_Twins`):
- `Demographics_Table.csv`, `SleepParameters_Table.csv`.
- Heritability output for frequency / amplitude / bandwidth.

## Scripts

`Results6_Twins.m` recomputes the manuscript's **Iota in twin children**
section independently of the main Results_Text script. Run it after
`Analysis1_Twins.m`; its calculation blocks come from `StatsNew.m` and are
written directly in the script, with the original local twin helpers retained.
It prints statistical subheadings and copyable text, and saves
`Results6_Twins_output.txt` and
`Results6_Twins_results.mat` in the twin `Paths.Results/Stats` folder.
Parameters use the original `Parameters = twinParameters()` setup.
Set `ResultsTextTwinOutputFolder` to override only the output directory.

Run in this order:

1. `Prep1_AssembleData.m` — converts each twin's externally-computed spectra and scoring into the project's standard per-recording `.mat` format (epochs × channels × frequencies; scoring code; chanlocs).
2. `Prep2_Oscip.m` — runs specparam (`oscip.fit_fooof_multidimentional_matlab`; frequency range 2–45 Hz, peak width 0.5–20 Hz, error 0.15, R² 0.95, exponent 0.5–4.0) on the assembled data, removes the last 4 non-EEG channels, applies `specparam_artefact_detection`, saves cleaned specparam output.
3. `Analysis1_Twins.m` — assembles peak metadata (one peak per band per stage), periodic topographies, REM spectra, and twin-pair structure into `TwinData.mat`.
4. `Figure7_Twins.m` — twin reliability figures:
   - A: twin 1 vs twin 2 scatter for frequency, amplitude, bandwidth.
   - B: REM periodic spectra for 5 MZ and 5 DZ example pairs.
   - C: REM iota topographies for 3 MZ example pairs.
   - D: REM iota topographies for 3 DZ example pairs.
   - Supplementary: spectra and topographies for all pairs.
5. `Stats_Twins.m` — heritability statistics:
   - Falconer's ACE model for frequency, amplitude, bandwidth (`falconers`).
   - Within-pair Pearson correlations split by zygosity; heritability A = 2 × (r_MZ − r_DZ).
   - Proportion of pairs with iota peak frequencies within 2 Hz.

**Other:**

- `Methods1_Data.m` — sex + zygosity table; standard sleep parameters per twin group from individual specparam files.
- `QuickCheck1_Topographies.m` — saves per-recording iota topographies for visual inspection.
- `Troublshoot.m`, `untitled6.m` are scratch and not part of the pipeline.

## Parameters

`twinParameters.m` extends `commonParameters.m`:
- `EpochLength = 30` s.
- `Channels.Remove = [20 22 29 34 44 49 52 56 59 60]` — edge / non-EEG channels for the twins cap.
- `MinStageMinutes = 10` min, inherited from `commonParameters.m` and shared with the main analysis. With 30-second epochs, at least 200 epochs of a stage are required.
- `MinChannelData = 30` min, `MinGap = 1` min, and `MaxChannelsToInterpolate = 20` are also inherited from `commonParameters.m`.
- Both twin and main preprocessing/analysis inherit one `FOOOF` configuration from `commonParameters.m`, matching the manuscript: minimum R-squared 0.95, maximum error 0.15, exponent range 0.5–4.5, and offset range −1–5. There is no separate preprocessing preset. The quality thresholds are applied during epoch-level artefact detection; neither stage-average fitting helper currently applies an additional R-squared/error rejection threshold.
- Peak prominence and peak distance are explicitly read from `commonParameters.m` in both main and twin analyses.
- Scoring labels and codes come from the shared `Parameters.Labels` structure.
- The twin pipeline consumes externally computed spectra and their supplied frequency vector. It does not apply the raw-EEG resampling settings used by the KISPI/NIN/SMART importers.

### Rebuilding after a stage-duration change

Start at `Analysis1_Twins.m`, which applies `MinStageMinutes` and overwrites `Cache/TwinSpecparam.csv`, `Cache/TwinSpecparam.mat`, and `Cache/TwinData.mat`. Both MAT caches now include `Parameters` to record the settings used.

Then rerun `Methods1_Data.m`, `Results6_Twins.m`, and `Figure6_Twins.m` to refresh the dependent tables, results, and figures. Raw import and `Prep2_Oscip.m` do not need to be rerun for a stage-duration change. Existing caches do not update automatically when parameter definitions change.

The final shared epoch-level quality thresholds preserve the original preprocessing settings. Preprocessing outputs generated before the parameter cleanup can be reused. Only if preprocessing was run with the temporary stricter settings (R-squared 0.98, error 0.10, exponent range 0–4) must those outputs be regenerated with `Prep2_Oscip.m` (`Refresh = true`). Regenerated preprocessing files record `Parameters`.
- FOOOF: range 2–45 Hz, peak width 0.5–20 Hz, max error 0.15, min R² 0.95, exponent range 0.5–4.5, offset range −1–5.

## Methods

### Preprocessing

Pre-computed power spectra and hypnograms are loaded for each twin. Scoring is converted to the project's numeric format (N3 = −3, N2 = −2, N1 = −1, W = 0, r = 1). Edge and non-EEG channels (20, 22, 29, 34, 44, 49, 52, 56, 59, 60) are removed. Spectra are smoothed with a 3-bin median filter then a 2-Hz mean filter, and the aperiodic component is fit with specparam (`oscip.fit_fooof_multidimentional_matlab`, range 2–45 Hz, peak width 0.5–20 Hz). Epochs are excluded if model error > 0.15 or R² < 0.95, or if exponent / offset fall outside 0.5–4.5 / −1–5. Recordings with fewer than 30 min of clean data or gaps shorter than 1 min are excluded.

### Peak Detection

Iota peaks are detected on stage-averaged periodic spectra using the same procedure as `scripts4_Analysis` (min peak prominence 0.01, min peak distance 1 Hz; `oscip.detect.peaks_by_band_by_stage`). Each peak is characterised by frequency (Hz), amplitude (periodic power units), and bandwidth (Hz). Topographies of periodic power are computed at each recording's individual peak frequency using a window of ±(peak bandwidth / 2) Hz.

### Statistics

Genetic contributions to REM iota peak frequency, amplitude, and bandwidth are estimated using Falconer's ACE model (`falconers`). Within-pair Pearson correlations are computed separately for MZ and DZ pairs; heritability (A) ≈ 2 × (r_MZ − r_DZ). The proportion of pairs with iota peaks within 2 Hz of each other is compared between MZ and DZ.

## Notes

- The Bern dataset uses a 60-channel cap with its own chanlocs file (`Metadata/chanLocs.mat`), not the HydroCel 128-channel layout used elsewhere in the project.
- Coordinated with AM (Anjela Markovic).
- `Prep2_Oscip.m` currently truncates to channels 1:60 (`EpochPower = EpochPower(1:60, :, :)`) before fitting specparam.
