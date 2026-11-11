# iota-demographics

This project aims to characterize iota oscillations as comprehensively as possible across a range of datasets, populations, and conditions.

The following readme was written largely by ChatGPT. The bulk of the code was written by a human (SS) with later LLM edits and additions. A minimum of structure was also provided by the LLM, but my recommendation is to just ask another one for which snippets of code does what; its not necessarily the easiest to navigate, sorry :/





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

### Our GitHub toolboxes

- [eeg-oscillations](https://github.com/snipeso/eeg-oscillations) (`oscip`) — spectral analysis and MATLAB specparam implementation.
- [sleep-prep](https://github.com/snipeso/sleep-prep) (`sprep`) — EEG preprocessing and artefact handling.
- [chART](https://github.com/snipeso/chART) — plotting and figure export.
- [Matcycle](https://github.com/HuberSleepLab/Matcycle) (`cycy`) — cycle-by-cycle analyses; checked at startup.

### Official MathWorks toolboxes

MATLAB R2025b, with:

- Signal Processing Toolbox.
- Statistics and Machine Learning Toolbox.
- Curve Fitting Toolbox.
- Optimization Toolbox.
- Parallel Computing Toolbox (optional).

### External packages and code

- [EEGLAB](https://eeglab.org/) — EEG processing and topographic plotting.
- [FieldTrip](https://www.fieldtriptoolbox.org/), [SleepTrip](https://github.com/coxroy/sleeptrip), and [BIDS-MATLAB](https://github.com/bids-standard/bids-matlab) — NIN data import; run `st_defaults` first.
- [ICLabel](https://github.com/sccn/ICLabel) — optional ICA workflow.
- [FOOOF Python package and MATLAB wrapper](https://github.com/fooof-tools/fooof_mat) — older Python-backed examples and comparison tests only.

Bundled contributions:

| Code | Author | Location |
| --- | --- | --- |
| `ICC.m` | Arash Salarian | `functions/external/` |
| [`fdr_bh`](https://www.mathworks.com/matlabcentral/fileexchange/27418-fdr_bh) | David M. Groppe | `functions/Mass_univariate_erp_toolbox/` |
| `sigm_fit` | R P | `eeg-oscillations/+oscip/+external/` |
| [ColorCET](https://colorcet.com/) | Peter Kovesi, *Good Colour Maps: How to Design Them* (2015), [arXiv:1509.03700](https://arxiv.org/abs/1509.03700) | `chART/+chART/+external/` |
| `rgb2hsl.m` / `hsl2rgb.m` | Vladimir Bychkovsky, based on Suresh E Joel | `chART/+chART/+external/` |


Citations:

- Arash Salarian (2026). Intraclass Correlation Coefficient (ICC) (https://www.mathworks.com/matlabcentral/fileexchange/22099-intraclass-correlation-coefficient-icc), MATLAB Central File Exchange. Retrieved August 11, 2026.
- R P (2026). sigm_fit (https://www.mathworks.com/matlabcentral/fileexchange/42641-sigm_fit), MATLAB Central File Exchange. Retrieved November 10, 2026.



## Common parameters

`commonParameters.m` at the project root is shared across all folders. Each folder also has its own parameter file (`artiParameters`, `icaPrepParameters`, `analysisParameters`, `twinParameters`, etc.) that extends `commonParameters` with stage-specific settings.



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
- `d` is Cohen's d, computed by the basic `cohenD.m`. Two standard forms are used:
  - **Paired** (`d_z`): mean of the difference scores over their SD,
    `d = mean(x - y) / std(x - y)`.
  - **Unpaired** (`d_s`): mean difference over the pooled SD,
    `d = (mean1 - mean2) / s_pooled`, where
    `s_pooled = sqrt(((n1-1)·s1² + (n2-1)·s2²) / (n1 + n2 - 2))`.
- Degrees of freedom are not printed by default — `N` is reported instead,
  since df only adds information when it departs from the sample size (e.g. a
  Welch-corrected unpaired test, where `stat_fragment` can append `df`).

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

