# scripts4_Analysis

Main analyses and figures for the iota demographics paper. Each analysis script builds a cache file under `Paths.Cache`; figure and stats scripts read from those caches and can be rerun independently.

## Inputs

Per-recording specparam `.mat` files from `scripts2_PreprocessingBasic` (`Paths.SourcePower = <Core>/Processed/Specparam/<Dataset>/`), each containing:
`EpochPower`, `PeriodicPower`, `Frequencies`, `FrequenciesPeriodic`, `Artefacts`, `Scoring`, `ScoringIndexes`, `Chanlocs`, `Exponents`, `Offsets`, `Time`.

Metadata table: `<Core>/Metadata/AllMetadata.csv`.

## Outputs (cache files in `Paths.Cache`)

| File | Contents |
|------|---------|
| `AverageStagePeaks.mat` | All periodic peaks per stage on the core-channel-averaged spectrum (with and without harmonic filtering), plus the dominant iota and lower-frequency peak per stage for harmonic matching (`MatchHarmonics`). |
| `AllStagePeaksByBand.mat` | `Metadata` with one peak per band per stage per recording, log-power and periodic power per band, per-stage exponent/offset. Also `Top10ChannelsREMBands`, `AllPeriodicPeaks`, `AllPeriodicSpectra`, `FrequenciesPeriodic`. |
| `CyclePeriodicActivity.mat` | `AllCycleData` (per-REM-bout: cycle index, REM duration, fragmentation, band power at individual peak frequencies) and `Metadata` with standard sleep parameters (TST, sleep efficiency, SOL, REM lat, WASO, stage percentages). |
| `Topographies.mat` | `PowerTopographies`, `PeriodicTopographies`, `CustomTopographies` — `Recording × Channel × Stage × Band` arrays for log-power, periodic power, and custom-band periodic power. |
| `Transitions.mat` | Z-scored band power timecourses around REM onset/offset (`TransitionsIntoREM`, `TransitionsOutofREM`), averaged per participant, plus per-bout matrices and `MetadataUnique`. |
| `TransitionSigmoids.mat` | Sigmoid parameters for transition curves (`SigmoidsIntoREM`, `SigmoidsOutofREM`, `ModelsIntoREM`, `ModelsOutofREM`, `TransitionMetadata`). |

## How to run

`RunAll.m` runs the analyses, then the figures, in order:

**Analyses (build caches):**

1. `Analysis1_DetectAverageStagePeaks.m` — all peaks on the core-channel-averaged periodic spectrum per stage, with and without harmonic filtering; extracts dominant iota and lower-frequency peak per stage.
2. `Analysis2_DetectStagePeaksByBand.m` — one peak per band per stage per channel; total and periodic power per band; aperiodic parameters; optional quick-look REM iota plot per recording.
3. `Analysis3_PowerByCycles.m` — per-REM-bout periodic band power at each recording's individual peak frequency (top 10 channels per band from Analysis2); standard sleep parameters; cycle fragmentation metrics.
4. `Analysis4_Topographies.m` — per-channel average power topographies for all stages, bands, and recordings (total, periodic, custom-band periodic).
5. `Analysis5_Transitions.m` — z-scored band power timecourses around REM onset/offset, with stable-bout filtering.
6. `Analysis6_TransitionSigmoids.m` — fits sigmoids to beta and iota transitions to extract onset/offset times per participant.

**Figures (run independently once caches exist):**

- `Figure1_SleepStageSpecificity.m` — distribution of all periodic peaks across stages and age (harmonics excluded in main, included in suppl).
- `Figure2_TheProblem.m` — examples of iota variability across individuals (clear / weak / broadband / absent); spectral hypnograms; two-session spectra.
- `Figure3_TheSolution.m` — peak detection properties, inter-session reliability, prevalence by amplitude category.
- `Figure4_BandSpecificity.m` — custom band detection example, band power timecourses, power vs periodic vs peak amplitude across stages, REM transitions, iota–REM-duration correlations.
- `Figure5_AgeEffects.m` — age effects on frequency, amplitude, bandwidth; topographies by age group; narrowband/broadband example spectra.
- `Figure6_BandwidthEffects.m` — cycle effects split by bandwidth (narrow vs broad); transitions by bandwidth; sigmoid-fitted transition timing.
- `Figure7_WithinSubjects.m` — within-subject spectral consistency across longitudinal sessions.

**Stats (no figures, run after the corresponding analysis):**

- `Methods1_Data.m` — dataset composition, participant demographics, handedness,
  and sleep-parameter tables supporting the Methods/data description.

- `Results1_OverviewOfPeaks.m` — channel-average iota counts and percentages by
  stage: potential harmonic, non-harmonic, and no detected peak. Matches Suppl.
  Figure 1.2D (2 Hz harmonic tolerance; one selected recording per participant).
  Saves text, CSV and MAT results under `Paths.Stats`. All selected
  participants form each denominator, including missing stage spectra as no peak.

- `Results2_MeasurementStability.m` through `Results5_TopographyVariants.m` — independent
  scripts for the paper's sections, with calculations and copyable reporting text
  together. Each writes its report as `<script>.txt` alongside its MAT file
  under `Paths.Stats`, defined in `analysisParameters.m` as the `Stats` folder
  under `Paths.Results`. Each script calls `check_folder` before saving.
  Analysis blocks retain the original variable names and statistical calls.
  Writing logic is in local functions at the bottom. Unreported checks and
  diary logging are omitted. Band edges are reported only in Figure1.
  See `manuscript-review/Results_Text_map.md` for sources and the author-requested
  boundary changes retained inside those blocks.
  Subsections use underscores: `Results3_1_WakeVsREM`, `Results4_1_REMCycles`,
  and `Results4_2_GroupDifferences`. Numbers match the paper after dropping `3.`.
  Twin reporting runs independently via `scripts5_Twins/Results6_Twins.m`.
  Results2 retains statistics stated in the manuscript prose: amplitude means,
  detection and single-night mismatch rates, frequency agreement, and REM iota
  ICCs for all peaks and mean amplitude ≥ 0.3 pp. Per-quantile ICCs, the sigma
  reference ICC and figure-only Pearson correlations remain in the figure script.
  Results3 saves the REM versus other stage comparisons as `SupplTable1_Power.csv`,
  `SupplTable2_PeriodicPower.csv` and `SupplTable3_PeakAmplitude.csv`.
  Results4_1 and Results4_2 each save one `*_models.txt` report with the full
  MATLAB display for every fit. Results5 saves one `*_model.txt` file per fit.

- `Stats1.m` — mixed-effects models for iota peak properties (Age, Sex, Group, with random intercept per participant). Designed to share the `Figure3_TheSolution.m` workspace — no `clear` at the top.
- `Stats1_BasicDemographics.m` — age-group summary stats from `CyclePeriodicActivity.mat`.
- `Stats1_CycleFactors_MixedEffects.m` — model selection for cycle-level iota power: three-way interaction (Bandwidth × CycleIdx × REMDur), age contribution, amplitude moderation.

**Other:**

- `Demographics.m` — age/sex/group and standard sleep parameter tables; age-matches patients to controls (`match_participants`) and runs unpaired t-tests with FDR. Writes `Demographics_Table.csv` and `SleepParameters_Table.csv`.
- `ManualTopoScoring.m` — GUI for manually classifying REM iota topographies into categories. Keyboard-driven (1–9 / 0 / D / E / X / Enter); see header comments for full key bindings. Reads `Topographies.mat`.

## Parameters

- `analysisParameters.m` — paths, peak-detection thresholds (`MinPeakProminance = 0.02`, `MinPeakDistance = 1` Hz, `HarmonicsRange = 1` Hz), amplitude bins, plotting properties.
- `commonParameters.m` (project root) — datasets, epoch lengths, FOOOF settings, band definitions, channel layout (`coreEEG`, `outerEdge`, `innerEdge`, `notEEG`).

Key thresholds:
- `MinStageMinutes = 10` — recordings with less artefact-free data in a stage are excluded from stage-specific analyses.
- `IotaThresholds = [-inf 0.1 0.3 inf]` — amplitude bins.
- `AmplitudeThreshold = 0.3` — used to restrict frequency/bandwidth analyses to recordings with clear iota.
- `SplitBandwidthValue = 6` — bandwidth split for narrow/broad iota.
- `PreferSession2 = true` — when multiple sessions exist per participant, use session 2.

## Methods

### Preprocessing

Artefactual epochs identified in `scripts2` are removed and data is restricted to core EEG channels (`Channels.coreEEG`: 128-channel cap minus 6 non-EEG and the outer/inner-edge channels). Recordings with fewer than 10 min of artefact-free data in a given sleep stage are excluded from stage-specific analyses.

### Spectral Analysis

For each recording, epoch-level power spectra are averaged within each sleep stage (N3, N2, N1, wake, REM). The aperiodic component is re-estimated from the stage-averaged spectrum using specparam (frequency range = 2–45 Hz; median smoothing span = 3 bins; mean smoothing span = 2 Hz; `oscip.compute.periodic_stage_power`). Total power is the mean log-power across artefact-free epochs within each band (theta 4–8, alpha 8–12, sigma 12–16, beta 16–25, iota 25–40 Hz). Periodic power is the mean of the aperiodic-corrected spectrum within each band.

### Peak Detection

Oscillatory peaks are detected on the stage-averaged periodic spectrum by band using local maxima (minimum peak prominence 0.02, minimum peak distance 1 Hz; `oscip.detect.peaks_by_band_by_stage`). For each band and stage a single peak is retained, characterised by frequency (Hz), amplitude (periodic power units), and bandwidth (Hz; FWHM). Peaks within 1 Hz of an integer harmonic of the dominant lower-frequency peak are classified as harmonics and excluded from iota-specific analyses.

### Sleep Cycle Analysis

Sleep cycles are detected from the scored hypnogram (`sprep.scoring.detect_sleep_cycles`; minimum NREM 10 min/cycle). For each REM bout, periodic band power is averaged across the 10 channels with highest REM-stage periodic power at the individual peak frequency, within ±(peak bandwidth / 2) Hz of that frequency. REM fragmentation is the number of discrete REM bouts per hour of REM within each cycle. Standard sleep parameters (TST, sleep efficiency, SOL, REM latency, WASO, stage percentages) come from `sprep.scoring.standard_hypnogram_parameters`.

### Transitions and Sigmoids

Band power is upsampled to 10 s epochs, z-scored within session, and concatenated across bouts. ±5 min of data is taken around every REM onset/offset where the surrounding bouts are at least 5 min long and gaps are filled less than 1/3 of the time. Bouts are averaged per participant before being saved. Sigmoids are fit on smoothed (5-bin moving mean) per-participant transitions: beta and iota increase into REM and decrease out; sigma is treated as the opposite. Onset/offset times are extracted per participant.

### Statistics

Effects of age, sex, and diagnostic group on REM iota peak frequency, amplitude, and bandwidth are assessed with linear mixed-effects models (MATLAB `fitlme`; `Measure ~ Age + Sex + Group + (1|Participant)`). Frequency and bandwidth analyses are restricted to amplitude ≥ 0.3 power units. Test–retest reliability across sessions is quantified with ICC (two-way mixed, absolute agreement); inclusion threshold amplitude ≥ 0.1 in both sessions. Effect sizes: Hedges' *g* with bootstrapped CIs (`nBoot = 2000`). Significance threshold α = 0.05; 0.05–0.10 reported as trends.

## Notes

- `Stats1.m` has no `clear` at the top — it is designed to run in the same workspace as `Figure3_TheSolution.m`.
- In-script helper functions in `Figure2_TheProblem`, `Figure4_BandSpecificity`, and `Figure6_BandwidthEffects` are flagged for moving to `functions/` (`%suggested function:` comments).
- `Analysis2_DetectStagePeaksByBand` can save quick-look REM iota plots per recording alongside the source data (`toPlot = true`).
- `Analysis2` can also be re-run on the ICA-source data by uncommenting the alternative cache name (`AllStagePeaksByBand_ICA.mat`).
- `problem.csv` and the `.asv` autosave files are scratch and not part of the pipeline.
- `Old/` holds previous-iteration scripts kept for reference.
