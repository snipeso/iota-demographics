# iota-demographics

This project aims to characterize iota oscillations as comprehensively as possible across a range of datasets, populations, and conditions.

## Research questions

**What does it look like?**
- Individual differences in frequency
- Burst morphology (average duration, spread across channels, not harmonic)
- Consistency across measurements

**Who has it?**
- Proportion by age
- Sex differences
- Controls vs insomnia vs ADHD
- Genetic component (twins)

**When does it occur?**
- Relationship to sleep stages, transitions, and microarousals
- Repeated measures
- Wake tasks
- Homeostasis across sleep

**Where does it come from?**
- Source localization

**How does it relate to other oscillations?**
- Co-occurrence at the interindividual level; frequency correlates
- Timing correlations

**How detectable is it?**
- Heavy preprocessing vs none
- High-density vs 10-20 vs F3-F4
- In REM, 1 min, 5 min, 1 bout, whole night

## Pipeline

| Folder | Purpose | Output |
|--------|---------|--------|
| `scripts1_LoadingData` | Load raw EEG and scoring from each dataset into a common per-recording `.mat` format | `Preprocessed/Specparam/MAT/<Dataset>/` |
| `scripts2_PreprocessingBasic` | Whole-night artefact detection + specparam | `Final/Artefacts/<Dataset>/`, `Processed/Specparam/<Dataset>/` |
| `scripts3_PreprocessingICA` | ICA-based NREM/REM cleaning for source localization | `Preprocessed/ICASources/`, `Final/SourceLoc_119ch/` |
| `scripts4_Analysis` | Main analyses, figures, and stats for the demographics paper | `Cache/Demographics_Power/` |
| `scripts_Twins` | Twin-specific analyses (Bern dataset, heritability) | `Cache/` (under Twins data root) |

Run order within each folder is documented in its own README and in the `RunAll.m` script. The two preprocessing stages produce independent outputs: `scripts2` feeds `scripts4`, `scripts3` feeds source-localisation work.

## Dependencies

- [sleeptrip](https://github.com/coxroy/sleeptrip) — call `st_defaults` before running anything that uses it
- [bids-matlab](https://github.com/bids-standard/bids-matlab) — only needed to import NIN data
- `oscip`, `sprep`, `chART`, `cycy` — sibling repos in `../`. Required for FOOOF/specparam, artefact handling, plotting, and cycle-by-cycle analyses.
- EEGLAB
- MATLAB toolboxes: Signal Processing, Curve Fitting, Statistics and Machine Learning

`commonParameters.m` calls `check_packages({'eeglab', 'chART', 'cycy', 'oscip'})` at startup — make sure these are on the path.

## External code

This code used the external MATLAB functions Intraclass Correlation Coefficient (ICC; Salarian, 2026) and SSankey (Liu / slandarer, 2026), obtained from MATLAB Central File Exchange and distributed under the BSD 2-Clause and BSD 3-Clause licenses, respectively. Following MATLAB Central's recommended citation format, the corresponding references are: Arash Salarian (2026). *Intraclass Correlation Coefficient (ICC)* (https://www.mathworks.com/matlabcentral/fileexchange/22099-intraclass-correlation-coefficient-icc), MATLAB Central File Exchange. Retrieved August 11, 2026; and Zhaoxu Liu / slandarer (2026). *sankey plot* (https://www.mathworks.com/matlabcentral/fileexchange/128679-sankey-plot), MATLAB Central File Exchange. Retrieved August 11, 2026. The complete license notices are provided in [`license_ICC.txt`](functions/external/license_ICC.txt) and [`license_SSankey.txt`](functions/external/license_SSankey.txt).

## Datasets

**KISPI** (Zurich children's hospital, 20 s epochs, 50 Hz line noise; configured in `commonParameters.m`)
- `SleepLearning`, `Rebound`, `ADHD`, `Synhom`, `EmoReact`, `BMS`, `BMSAdults`, `BMSSL`, `BMSSLmemo`, `EPISL`
- (`Providence` — US line noise, currently commented out)

**NIN** — Netherlands Institute for Neuroscience (30 s epochs, BIDS-formatted)
- `ercp`, `ssmd`, `vici`, `wrap` — includes insomnia + controls

**SMART** — 30 s epochs, BrainVision format

**Bern** — twins (separate twin pipeline; see `scripts_Twins/`)

## Common parameters

`commonParameters.m` at the project root is shared across all folders. Each folder also has its own parameter file (`artiParameters`, `icaPrepParameters`, `analysisParameters`, `twinParameters`, etc.) that extends `commonParameters` with stage-specific settings.

Key shared parameters:
- Welch: 4 s window, 50% overlap.
- FOOOF: 2–45 Hz, peak width 0.5–20 Hz, max error 0.15, min R² 0.95, exponent range 0.5–4.5, offset range −1–5. These shared thresholds match the manuscript and apply to both main and twin epoch-level preprocessing.
- Bands: Theta 4–8, Alpha 8–12, Sigma 12–16, Beta 16–25, Iota 25–40 Hz.
- Thresholds: `MinTime = 120 s`, `MinChannels = 90`, `MinStageMinutes = 10`.
- Channels: 128-channel HydroCel GSN minus 6 non-EEG channels (49, 56, 107, 113, 126, 127). `coreEEG` additionally drops outer- and inner-edge channels.

## Statistics reporting

Statistical fragments printed by the stats scripts (and saved into the
supplementary stat tables) label each test statistic with a unique id, so the
test that was run can be inferred directly from the printed text. The id is set
by the statistic function itself (in `functions/stats/`) and stored on its
output struct as `StatID`; a single printer, `stat_fragment.m`, reads that id
and emits a consistent set of fields per test.

| Printed id | Test | Computed by | Fields shown |
|------------|------|-------------|--------------|
| `t_paired` | Paired (within-subject) t-test | `paired_ttest.m` | `t_paired = t, p, d, N` |
| `t_unpaired` | Unpaired (between-group) t-test | `unpaired_ttest.m` | `t_unpaired = t, p, d` (per-group Ns reported next to the group means) |
| `z_steiger` | Steiger's z (two dependent correlations) | `compare_corr_steiger.m` | `z_steiger = z, p` |
| `z_fisher` | Fisher's z (two independent correlations) | `compare_corr_fisher.m` | `z_fisher = z, p` |
| `R` | Pearson correlation | `corr` + `corr_fragment.m` | `R = r, p, N` |

Notes:
- `d` is Cohen's d, computed by the basic `cohenD.m` (no Hedges' g / bias
  correction, no MES toolbox) and stored in the t-test struct's canonical `d`
  field. Two standard forms are used:
  - **Paired** (`d_z`): mean of the difference scores over their SD,
    `d = mean(x - y) / std(x - y)`.
  - **Unpaired** (`d_s`): mean difference over the pooled SD,
    `d = (mean1 - mean2) / s_pooled`, where
    `s_pooled = sqrt(((n1-1)·s1² + (n2-1)·s2²) / (n1 + n2 - 2))`.
- Degrees of freedom are not printed by default — `N` is reported instead,
  since df only adds information when it departs from the sample size (e.g. a
  Welch-corrected unpaired test, where `stat_fragment` can append `df`).
- Pearson's r is the only correlation used, so it stays a plain `R`. If a
  Spearman correlation is ever added, label it `R_spearman` (and keep Pearson
  as `R`) — see the note in `corr_fragment.m`.

## Hand-picked example recordings in figures

Recordings hardcoded by filename in the figure scripts.

- `P040_BMS_Session1` (Figure 3, panel A)
- `P066_BMS_Session2` (Figure 3, panel D)
- `P002_ADHD_Session1` (Figure 3, panel D)
- `P076_BMSSL_Session1` (Figure 3, panel D)
- `P172_BMSAdults_Session1` (Figure 3, panel D)
- `P083_BMSSL_Session1` (Figure 2, row A; Figure 4, panels A–B)
- `P083_BMSSL_Session2` (Figure 2, row A)
- `P204_EPISL_Session1` (Figure 2, row B)
- `P204_EPISL_Session2` (Figure 2, row B)
- `ssmd0122_ssmd_Session1` (Figure 2, row C)
- `ssmd0122_ssmd_Session2` (Figure 2, row C)
- `P242_Rebound_Session1` (Figure 2, row D)
- `P242_Rebound_Session3` (Figure 2, row D)
- `P003_ADHD_Session1` (Figure 5, panel E — young narrowband)
- `ercp1062_ercp_Session1` (Figure 5, panel E — young broadband)
- `P188_EPISL_Session1` (Figure 5, panel E — adult narrowband)
- `P236_Rebound_Session2` (Figure 5, panel E — adult broadband)
- `P188_EPISL_Session2` (Figure 6, panel F)
- `ercp1214_ercp_Session1` (Figure 6, panel F)
- `P174_BMSAdults_Session2` (Suppl Fig 1-1)
- `P137_SleepLearning_Session2` (Suppl Fig 1-1)
- `P049_BMS_Session2` (Suppl Fig 1-1)
- `ercp1130_ercp_Session1` (Suppl Fig 1-1)
- `wrap0012_wrap_Session1` (Suppl Fig 1-1)
- `P249_SleepLearning_Session1` (Suppl Fig 1-1)

Figure 7 (`Figure7_TopographyVariants.m`) and the twins Figure 7 (`scripts_Twins/Figure7_Twins.m`) don't hardcode filenames — they pick examples by row index into `Cache/GuiCache.mat` and `MetadataStruct` respectively.

## TODO

### Preprocessing pipeline
- Create preprocessing pipeline (should work for both sleep and wake)
- Create function for selecting peak (find peaks, check not harmonic, assign confidence score)
- Create function for processing sleep onset
- Check MATLAB FOOOF
- When removing ICA components: plot and save for human inspection

**Channel interpolation (256 → 128, when needed):**
```matlab
EEGshort.chanlocs = normalize_chanlocs_struct(EEGshort.chanlocs, [126 31], [69 202], [202, 81]);
EEG2 = pop_interp(EEGshort, Chanlocs128Norm);
EEG2 = pop_select(EEG2, 'channel', find(~contains({EEG2.chanlocs.labels}, 'E')));
```

### Main analyses
- (with Elena): average power by stage topos; individual peak frequency topos
- (with Elena): source localization
- (with Elena + EK): figure out kids MRIs and channel localization
- Apply iota detection to twins → send to AM
- Apply iota detection across different preprocessing / channel counts
- Megatable of iota (frequency, amplitude, bandwidth, by stage) in sleep
  - Proportions by age, sex, patient group
  - Consistency across measurements
- Megatable of iota for wake tasks; compare to sleep in KISPI data
- Polish scripts for transitions; look at Amsterdam microarousals
- Iota across REM bouts
- Cycle-by-cycle analysis
- Topographies by frequency range (25–30, 30–35, 35–40, 40–45 Hz)

## Authors

- Elena Krugliakova
- Anjela Markovic
- Valeria Jaramillo
- Carina Volk
- Sven Leach
- Roy Cox
- Salome Kurth
- Sara Fattinger
- Eus van Someren
- Leila Tarokh
- Reto Huber
- Thomas Andrillon
- Fiona Pugin?
- Ines Wilhelm?

## Maybe

- Cleveland dataset (US line noise) — to see how far into the gamma range iota extends
