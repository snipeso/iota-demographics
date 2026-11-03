# Results migration checklist

- [x] Preserve one script per manuscript section, with matching heading numbers.
- [x] Keep twins in scripts5_Twins/Results6_Twins.m.
- [x] Read the pre-task source from Git commit f03bd79.
- [x] Copy original analysis blocks, comments, variable names, model calls and printouts.
- [x] Retain only the author's explicit amplitude, bandwidth and age-boundary changes.
- [x] Restore the original transition logic and original reliability calculations.
- [x] Add clearly marked Text for the paper blocks.
- [x] Remove P and the other shorthand aliases.
- [x] Compare the main model and transition blocks with Git source.
- [ ] Regenerate reports from the restored scripts in MATLAB (execution request declined).

- [x] Check the old Stats2/Stats3 blocks against the manuscript reporting; retain required calculations and local formatters in the section scripts.
- [x] Retire Stats2_Minor and Stats3_MixedModels; update RunAll to run Results_Text.

No additional reporting-function layer or dedicated test file is required.
The manuscript and the user's other document changes are untouched.

Latest organization: project-specific cycle and demographic prose is local to
the scripts, not in stats_disp. Results1 and its runner entry are removed.
There is no diary logging or source-file provenance in results headings.
Unreported Steiger/direction checks, age chi-squares, topography-type ICCs,
category-age logistic models, beta cycle LME, REM-time model, and reference-band
sex tests are omitted. Wake/REM uses the paired comparison reported in the paper.
