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

## Notes

<!-- Dataset-specific quirks, known issues -->
