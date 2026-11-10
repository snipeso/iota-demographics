# Results scripts and original code sources

The section scripts use analysis blocks copied from commit `f03bd79`, the
pre-task Git version. Original variable names, data processing and statistical calls are retained
for analyses reported in the paper; auxiliary checks and diary logging are removed.
Each Results script has one runnable MATLAB section named for its report. The
calculations and the report assembly run together, with comment subheadings
to mark individual analyses.

The original Stats2/Stats3 filenames below refer to Git commit `f03bd79`;
both old scripts have been retired. The section scripts contain the code they need.

| Paper section | Script | Original source in Git |
| --- | --- | --- |
| 3.1 Iota band limits | Figure1 only | Band-edge text remains in the figure; no Results1 script |
| 3.2 Iota stability across measurements | Results2_MeasurementStability.m | Stats2_Minor.m; Figure2_NightConsistency.m |
| 3.3 Iota specificity to REM sleep | Results3_REMSpecificity.m | Stats2_Minor.m, including its original local stage-statistics function |
| 3.3.1 Wake iota vs REM iota | Results3_1_WakeVsREM.m | Stats2_Minor.m |
| 3.4 Age effects on REM sleep iota | Results4_AgeEffects.m | Stats2_Minor.m; Figure4_AgeEffects.m |
| 3.4.1 REM cycle analysis | Results4_1_REMCycles.m | Stats3_MixedModels.m, complete cycle-model block |
| 3.4.2 Group differences on REM sleep iota activity | Results4_2_GroupDifferences.m | Stats3_MixedModels.m, complete demographic-model block; Stats2 sex-comparison block |
| 3.5 Heterogeneity in iota topographies | Results5_TopographyVariants.m | Stats2_Minor.m, complete spatial permutation block; Figure5_TopographyVariants.m |
| 3.6 Iota in twin children | scripts5_Twins/Results6_Twins.m | ICC/SEM and topography analyses, full statistical appendix, methods, and Figure 6 numerical summaries |

The main section scripts live in scripts4_Analysis and run independently or
through RunAll.m. Twins remain in their own folder and run separately.

## Explicit exceptions to the copied analysis

Only the author's previously requested boundaries are retained:

- High amplitude includes 0.3 pp: >=0.3.
- Narrow bandwidth is <6 Hz; the cycle model's original <= comparator is changed to <.
- The age-proportion groups match Figure 4 (<20, 20–40 inclusive, and >40).

Plotting is disabled for the band-edge function call. Output paths and diary
filenames are adapted to the separate scripts. Paper-ready sentences and
simple descriptive counts are added without refitting or replacing the
original analyses.

Other analysis changes from the earlier refactor have been removed. In
particular, the original transition block's second ValidPair assignment is
preserved; it has not been silently corrected. Wake/REM tests retain the
original amplitude-stratified comparisons. Reliability retains the original
ICC estimator. Following comparison with IotaDemographics_V4.docx, Results2
now reports only the two cumulative samples described in the prose: all valid
paired REM iota peaks and peaks with mean amplitude >=0.3 pp. The latter uses
the exact threshold rather than a quantile approximation. Per-quantile ICCs,
the N2 sigma reference ICC and figure-only Pearson correlations are omitted
from Results2; Figure2 retains its plotting calculations.

## Running and output

Run the desired section script after its analysis caches exist. Parameters
are loaded with the original `Parameters = analysisParameters()` (or
`twinParameters()`), with the original variable names throughout. There are
no P, M, U, N1 or N2 shorthand aliases.

Results scripts save their paper text as `<script>.txt` in `Paths.Stats`,
which is set in `analysisParameters.m` or `twinParameters.m`. Results4_1 and
Results4_2 each write a `*_models.txt` report containing all their fits. Results5
writes one `*_model.txt` file per fit. Results6 writes full twin model diagnostics to
`Results6_Twins_statistics.txt`. Each script calls `check_folder` before writing.

## Current verification status

The original lines of the cycle-model, demographic-model, transition, and
spatial permutation blocks were compared directly against Git, in order;
the requested bandwidth comparator change was the only analysis difference
allowed in the model comparison. The P alias has been removed.

The MATLAB execution request for this restoration was declined. Generated
reports from earlier runs have therefore not been regenerated from the
restored scripts; rerun the desired scripts before copying numbers.

Latest organization: project-specific cycle and demographic prose is local to
the scripts. Results1 exports the peak classification counts and prose.
There is no diary logging or source-file provenance in results headings.
Unreported Steiger/direction checks, age chi-squares, topography-type ICCs,
beta cycle LME, REM-time model, and reference-band sex tests are omitted.
Wake/REM uses the paired comparison reported in the paper.
