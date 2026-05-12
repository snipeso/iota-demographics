# scripts1_LoadingData

Imports raw EEG, scoring, and demographic metadata from the various source datasets and writes them out in a common per-recording `.mat` format that the rest of the pipeline can consume without knowing where the data came from.

## Inputs

Source data lives outside this repo and is dataset-specific:

- **KISPI** (`L:\Somnus-Data\...`): EGI `.raw` files + per-dataset CSVs (`Participants_<Dataset>.csv`, `Data_<Dataset>.csv`) + KISPI-format `.vis`/`.mat` scoring files.
- **NIN** (`E:\NIN_TEMP`, `T:\data\nin`): BIDS-formatted EEG (loaded with `bids-matlab`) + `selectedRecords.csv` metadata.
- **SMART** (`G:\MDD_Corinne`): BrainVision `.vhdr` recordings + `n_output_mat` scoring + `MissingSamples.csv` for handling recording gaps.

KISPI old participant codes are mapped to new anonymised codes via `Metadata/ParticipantCodesSleep.csv`.

## Outputs

One `.mat` file per recording, named `<Participant>_<Dataset>_Session<N>.mat`, saved under `Preprocessed/Specparam/MAT/<Dataset>/`. Each contains:

- `EEG` — EEGLAB structure, low-pass filtered at 50 Hz (60 Hz for Providence) and downsampled to 200 Hz, on a 128-channel HydroCel GSN layout.
- `Scoring` — numeric vector (N3 = −3, N2 = −2, N1 = −1, W = 0, R = 1).
- `Time` — hours from start, one element per scoring epoch.
- `Artefacts` — placeholder array (computed for real in `scripts2_PreprocessingBasic`).
- `Chanlocs` — channel locations.
- (NIN/SMART) `Arousals`, `Periphery`, `scoring_orig` as available.

Epoch length is 20 s for KISPI/Providence, 30 s for NIN/SMART.

Metadata is merged into a single `AllMetadata.csv` (in the metadata folder) with one row per participant-session.

## Scripts

Each dataset has its own subfolder. They are independent — run only the ones whose source data you have.

- `MergeMetadata.m` — combines KISPI's `Metadata_Children_Sleep.csv` and NIN's `selectedRecords.csv` into `AllMetadata.csv`, harmonising column names, sex (`f`/`m`), handedness, and group labels (`HC`/`ADHD`/`insomnia`).
- `Prep1_LoadKISPI_and_Filter/`
  - `Prep1_RAW2MAT.m` — reads EGI `.raw` per dataset, filters and downsamples, saves `<ID>_EEG_200Hz.mat`. The dataset to process is selected by uncommenting the relevant block at the top.
  - `Prep2_AssembleMetadata.m` — collects per-dataset participant + session CSVs, harmonises columns, computes age, writes `Metadata_Children_Sleep.csv`.
  - `Prep3_AssembleSleepData.m` — pairs each KISPI EEG file with its scoring (`load_kispi_scoring`) and saves the combined `EEG + Time + Scoring + Artefacts + Chanlocs`.
- `Prep2_LoadNiN/Prep1_EEG2MAT.m` — imports NIN BIDS recordings, downsamples 256 → 128 channels, filters, downsamples in time, and saves the same combined format as KISPI. Requires `sleeptrip` and `bids-matlab` on the path (`st_defaults` must have run).
- `Prep3_EmergencyScoring/` — used when scoring is missing for a KISPI file.
  - `SetupFileForScoringHero.m` — extracts the 14 scoring channels into bipolar montage and writes a small file for the ScoringHero web tool.
  - `ConverScoring.m` — reads the JSON ScoringHero export back into the project's `Scoring` format and re-saves the recording.
- `Prep4_LoadSMART/Prep1_EEG2MAT.m` — imports SMART BrainVision recordings, merges multi-part files (handling gap padding from `MissingSamples.csv`), resamples, and saves in the common format.

## Parameters

- `commonParameters.m` (project root) — dataset → epoch length, line noise, channel layout.
- Per-dataset preparation parameters live in each subfolder (`kispiPrepParameters.m`, `ninPrepParameters.m`, `smartPrepParameters.m`).

## Dependencies

- EEGLAB
- [sleeptrip](https://github.com/coxroy/sleeptrip) — `st_defaults` must be called first (needed for NIN BIDS import).
- [bids-matlab](https://github.com/bids-standard/bids-matlab) (NIN only)
- `sprep`, `oscip`, `chART` — sibling repos in `../`

## Notes

- Source paths are hardcoded — these scripts will only run on the machines where the raw data lives. Treat them as a recipe rather than a portable utility.
- The KISPI loop in `Prep1_RAW2MAT.m` is currently hardcoded to `inight = 29`; change the loop range to process more.
- 256-channel NIN data is downsampled to 128 channels via `downchannel_256_to_128`.
- "Providence" was originally part of KISPI but uses 60 Hz line noise and is currently commented out of `commonParameters.m`.
