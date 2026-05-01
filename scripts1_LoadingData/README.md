# scripts1_LoadingData

<!-- What this stage does: goal, what problem it solves -->

## Inputs

<!-- Raw data locations and formats per dataset -->

## Outputs

All scripts produce a `.mat` file per recording with:
- `EEG` — EEGLAB structure, 200 Hz, 50 Hz low-pass filtered
- `Scoring` — numeric array (REM: 1, wake: 0, N1: −1, N2: −2, N3: −3)

## Scripts

- `MergeMetadata.m` — <!-- what it does -->
- `Prep1_LoadKISPI_and_Filter/` — <!-- what it does -->
- `Prep2_LoadNiN/` — <!-- what it does -->
- `Prep3_EmergencyScoring/` — <!-- what it does -->
- `Prep4_LoadSMART/` — <!-- what it does -->

## Methods

### Preprocessing

Raw EEG recordings were imported from vendor-specific formats (EGI `.raw` for KISPI datasets; BIDS-formatted files for NIN) using EEGLAB. All recordings were low-pass filtered at 50 Hz (60 Hz for Providence, which used 60 Hz line noise) and downsampled to 200 Hz. Channel locations were assigned using a standard 129-channel HydroCel GSN layout.

### Sleep Scoring

Manually scored hypnograms were converted to a common numeric format: N3 = −3, N2 = −2, N1 = −1, wake = 0, REM = 1. Epoch lengths were 20 s for KISPI and Providence datasets and 30 s for NIN and SMART datasets.

### Metadata Assembly

Demographic and recording metadata (participant ID, dataset, session, age, sex, diagnostic group, condition) were extracted from institutional records for each lab. KISPI and NIN tables were harmonised and merged into a single file (`AllMetadata.csv`). Sex labels were standardised to `'f'`/`'m'`, group labels to `'HC'`/`'ADHD'`/`'insomnia'`.

## Notes

<!-- Dataset-specific quirks, known issues -->
