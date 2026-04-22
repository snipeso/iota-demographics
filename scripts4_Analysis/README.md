# scripts4_Analysis

Main analyses and figures for the iota demographics paper. Run scripts in `RunAll.m` order; figures and stats can be rerun independently once analysis caches exist.

## Inputs

Preprocessed Specparam `.mat` files from `scripts3_PreprocessingICA`, one per recording, each containing:
`EpochPower`, `PeriodicPower`, `Frequencies`, `FrequenciesPeriodic`, `Artefacts`, `Scoring`, `ScoringIndexes`, `Chanlocs`, `Time`

## Outputs (cache files)

| File | Contents |
|------|---------|
| `AllStagePeaks.mat` | All detected peaks per stage (with and without harmonic filtering), plus dominant iota/lower-frequency peak per stage for harmonic matching |
| `AllStagePeaksByBand.mat` | One peak per band per stage per recording; total and periodic power per band |
| `CyclePeriodicActivity.mat` | Per-cycle table: REM duration, fragmentation, and band power at individual peak frequencies |
| `Topographies.mat` | Recording × Channel × Stage × Band arrays for total power, periodic power, and custom-band periodic power |
| `Transitions.mat` | Band power timecourses around REM onset/offset, averaged per participant and saved per bout |

## How to run

Run `RunAll.m`. Scripts execute in this order:

1. `Analysis1_DetectAllStagePeaks.m` — all spectral peaks per stage (harmonic-filtered and unfiltered); extracts dominant iota and lower-frequency peaks for harmonic matching
2. `Analysis2_DetectStagePeaksByBand.m` — one peak per band per stage; also saves total and periodic power; produces quick-look plots of detected REM iota peaks
3. `Analysis3_PowerByCycles.m` — tracks band power across sleep cycles at individual peak frequencies
4. `Analysis4_Topographies.m` — per-channel average power topographies for all stages, bands, and recordings
5. `Analysis5_Transitions.m` — band power timecourses around REM onset/offset

Figures and stats (run independently once caches are ready):

- `Figure1_TheProblem.m` — example spectral hypnograms showing iota variability across individuals
- `Figure2_TheSolution.m` — peak detection properties, inter-session reliability, prevalence by amplitude
- `Figure3_SleepStageSpecificity.m` — distribution of periodic peaks by stage and age; harmonic analysis
- `Figure4_BandSpecificity.m` — custom band detection, band timecourses, power comparisons, transitions
- `Figure5_AgeEffects.m` — age effects on frequency, amplitude, bandwidth; topographies by age group
- `Figure6_BandwidthEffects.m` — cycle effects split by bandwidth; transition timing
- `Stats1.m` — mixed-effects models for iota peak properties (run after Figure2)
- `Stats1_CycleFactors_MixedEffects.m` — model selection for cycle-level iota power

## Parameters

- `analysisParameters.m` — all analysis-specific parameters (paths, thresholds, band channels)
- `commonParameters.m` (project root) — shared parameters across all script folders

## Notes

- `Stats1.m` has no `clear` at the top — it is designed to run in the same workspace as Figure2.
- In-script functions in Figure1, Figure4, and Figure6 are candidates for moving to the `functions/` folder (marked with `%suggested function:` comments).
- `Analysis2` produces a quick-look plot per recording saved alongside the source data for manual inspection.
