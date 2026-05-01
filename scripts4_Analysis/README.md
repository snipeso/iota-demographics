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

## Methods

### Preprocessing

Artefactual epochs identified in scripts2 were removed and power data were restricted to core EEG channels (128-channel cap, excluding 6 non-EEG electrodes and peripheral/inner-edge channels). Recordings with fewer than 10 min of artefact-free data in a given sleep stage were excluded from stage-specific analyses.

### Spectral Analysis

For each recording, epoch-level power spectra were averaged within each sleep stage (N3, N2, N1, wake, REM). The aperiodic component was re-estimated from the stage-averaged spectrum using specparam (frequency range = 2–45 Hz; median smooth span = 3 bins; mean smooth span = 2 Hz; `oscip.compute.periodic_stage_power()`). Total power was computed as the mean log-power across artefact-free epochs within each frequency band (theta: 4–8 Hz, alpha: 8–12 Hz, sigma: 12–16 Hz, beta: 16–25 Hz, iota: 25–40 Hz). Periodic power was computed as the mean of the aperiodic-corrected spectrum integrated over each band.

### Peak Detection

Oscillatory peaks were detected in the stage-averaged periodic spectrum per band using local maxima detection (minimum peak prominence = 0.02, minimum peak distance = 1 Hz; `oscip.detect.peaks_by_band_by_stage()`). For each band and stage, a single peak was retained, characterised by its frequency (Hz), amplitude (periodic power units), and bandwidth (Hz, defined as the full width at half maximum). Peaks within 1 Hz of an integer harmonic of the dominant lower-frequency peak were classified as harmonics and excluded from iota-specific analyses.

### Sleep Cycle Analysis

Sleep cycles were detected from the scored hypnogram (`sprep.scoring.detect_sleep_cycles()`; minimum NREM duration = 10 min per cycle). For each REM bout, periodic band power was averaged across the 10 channels with the highest REM-stage periodic power at the individual peak frequency, within a window of ±(peak bandwidth / 2) Hz centred on that frequency. REM fragmentation was quantified as the number of discrete REM bouts per hour of REM sleep within each cycle. Standard sleep parameters (total sleep time [TST], sleep efficiency, sleep onset latency [SOL], REM latency, wake after sleep onset [WASO], and percentage of each stage) were computed using `sprep.scoring.standard_hypnogram_parameters()`.

### Statistics

The effects of age, sex, and diagnostic group on REM iota peak frequency, amplitude, and bandwidth were assessed using linear mixed-effects models (MATLAB `fitlme()`; formula: `Measure ~ Age + Sex + Group + (1|Participant)`). Frequency and bandwidth analyses were restricted to recordings with iota amplitude ≥ 0.3 power units. Test–retest reliability of iota peak frequency across sessions was quantified using intra-class correlation (ICC; two-way mixed-effects, absolute agreement model; threshold for inclusion: amplitude ≥ 0.1 power units in both sessions). Effect sizes are reported as Hedges' *g* (bootstrapped confidence intervals, n = 2000 iterations). The significance threshold was α = 0.05; values between 0.05 and 0.10 are reported as trends.

## Notes

- `Stats1.m` has no `clear` at the top — it is designed to run in the same workspace as Figure2.
- In-script functions in Figure1, Figure4, and Figure6 are candidates for moving to the `functions/` folder (marked with `%suggested function:` comments).
- `Analysis2` produces a quick-look plot per recording saved alongside the source data for manual inspection.
