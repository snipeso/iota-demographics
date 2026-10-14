# Manuscript text audit findings

Scope: text in `manuscript-review/work/manuscript.txt` and `tables.txt`, including captions, table cells, methods, and bibliography. Findings below are limited to factual, numerical, technical, reference, and objective transcription errors; style and clarity preferences are excluded. No manuscript or code was edited.

## High-confidence internal inconsistencies

### Twin sample count

- **Section:** Results, twin sample description; P0090.
- **Exact quote:** “including 19 monozygotic (MZ, i.e. ‘identical’ twins) and 13 dizygotic pairs (DZ, ‘fraternal’ twins)”
- **Issue/evidence:** This describes 32 pairs/64 people. The abstract objective (P0040), Methods (P0255), next paragraph (P0091), and all reported pair counts specify 31 pairs: 18 MZ and 13 DZ (62 people). P0090's MZ count is inconsistent and likely should be 18.
- **Confidence:** High.

### Minimum age in the analyzed sample

- **Sections:** Abstract (P0030), Introduction (P0039), Results/Discussion (P0098), Methods data subsets (P0252), and Table 1 total (P0233).
- **Exact quotes:** “individuals 7 to 70 years old” (P0030); “578 participants 7 to 70 years old” (P0252); Table 1 total age “8-70” (P0233).
- **Issue/evidence:** The final analyzed sample is described with a minimum age of 7 in several places, but Table 1 reports a minimum of 8. Table 1 is the final analysis sample, while P0240 says the broader Zurich source pool included ages 7–26, so the final-sample minimum should be confirmed and the repeated statements made consistent.
- **Confidence:** High that there is a contradiction; exact correct minimum needs source-data confirmation.

### One-sided versus two-sided residual threshold

- **Sections:** Methods, spectral-domain artefact rejection (P0278); Supplementary Figure 4.12 caption (P0537).
- **Exact quotes:** P0278: “deviated from the otherwise linear trend present in the data by z > 10”; P0537: “marks as artefact any segment that has abs(z) > 10.”
- **Issue/evidence:** These specify different rejection rules. One excludes only positive residual outliers; the other excludes both positive and negative outliers. P0537's explicit absolute-value rule is the more complete description, but the intended implementation should be checked and stated consistently.
- **Confidence:** High.

### Citation absent from bibliography

- **Sections:** Table 1, Zurich 2019b reference (P0181); Methods, Zurich dataset description (P0241); bibliography (P0321 onward).
- **Exact quote:** “Krugliakova et al. (2020)” (P0181).
- **Issue/evidence:** The cited 2020 work is absent from the bibliography. The bibliography contains Krugliakova et al. (2022), which is also cited in P0241, but that does not supply the 2020 reference. Confirm the intended work/year and add or correct the entry.
- **Confidence:** High that the 2020 citation is missing.

## Technical/statistical items to verify

### ICC notation differs between methods

- **Sections:** Methods (P0310 and P0312).
- **Exact quotes:** P0310: “intraclass correlation coefficients (ICC[1,A])”; P0312: “one-way random-effects, single-measure ICC(1,1).”
- **Issue/evidence:** The manuscript uses different ICC notation for night-to-night measurement consistency and twin similarity. P0312 identifies a single-measure ICC(1,1), while P0310's ICC[1,A] is not explained and may denote a different form. Confirm the actual estimator used for the night-to-night analyses and report its model consistently.
- **Confidence:** Medium; requires checking analysis code/output.

### Paired-test effect-size definition: current code and historical code differ

- **Sections:** Methods statistics (P0308), paired tests in Results P0057/P0058 and Supplementary Tables 2–3.
- **Exact quotes:** P0308: “Effect sizes are provided as Cohen’s d”; examples include P0058 “t = 15.13, p < .001, d = 1.11, N = 286” and “t = 10.04, p < .001, d = .81, N = 210.”
- **Issue/evidence:** The current code defines paired d as `d_z = mean(diff)/std(diff) = t/√N`. That yields about .895 and .693 for the quoted examples, rather than 1.11 and .81. A prior repository version used paired Hedges’ g, which standardizes using the average variance of paired measurements and applies a small-sample correction; this valid alternative can differ from `d_z`. The history establishes that these different estimators existed, but does **not** establish which produced the manuscript's reported values. This is a method/provenance check, not a confirmed arithmetic or labeling error. Check the original analysis outputs before changing the manuscript; name the estimator consistently in Methods and Results once confirmed.
- **Exact Git evidence:** In the immediate pre-switch revision `9dcf390e49b03f509ad8fc293d51f338e73dd2bf`, `commonParameters.m:127` sets `Stats.Paired.ES = 'hedgesg'`; `functions/stats/paired_ttest.m:96–100` delegates to `hedgesG` and stores the returned value in `Stats.d`; `functions/stats/hedgesG.m:69–74` calls `mes(..., StatsP.Paired.ES, 'isDep', 1)` and returns `stats.hedgesg`. In the same revision, `functions/hhentschke-measures-of-effect-size-toolbox-3d90ae5/mes.m:644–655,676–679` shows the paired Hedges-g formula and small-sample correction. The switch is explicit in commit `5e2b40c9712679f1886bcb486ee510a007ac0ca4` (2026-06-08): it deletes `hedgesG.m`, removes `Stats.Paired.ES`, and changes `functions/stats/paired_ttest.m` to call `cohenD(..., true)`. Current code at `functions/stats/paired_ttest.m:15–16,99–101` documents/stores `d_z`; `functions/stats/cohenD.m:49–51` computes `mean(diffVals)/std(diffVals)`.
- **Confidence:** High for the documented historical/current code difference; manuscript-statistic provenance is unverified.

### Mixed-model sex contrast is labeled in the opposite direction

- **Section:** Results, group differences (P0078).
- **Exact quote:** “female vs male: beta = -0.108, t = -2.13, p = .034, df = 214”.
- **Issue/evidence:** The current model/report code uses coefficient `Sex_m` with females as the reference category, so the coefficient is male relative to female. The negative estimate means males have lower amplitude than females, consistent with P0079's direction (“amplitudes were larger in females”), but the parenthetical contrast label in P0078 says female vs male. Correct the contrast label (or reverse the estimate sign if retaining that order).
- **Confidence:** High.

## Objective typographical / terminology errors

- **P0011, affiliation:** “Faculty of Health Sciences and Medcine” → “Medicine.”
- **P0064:** “REM oeak frequencies” → “REM peak frequencies.”
- **P0104:** “could have ben expected” → “could have been expected.” Also, “correlated by 96%” gives a correlation coefficient as a percentage; report the coefficient (likely `r = .96`) or state the measure precisely.
- **P0273:** “per20 or 30 s segment” is missing a space (“per 20…”).
- **P0267:** “0.1 miV” is not a standard voltage unit; likely intended “0.1 mV.”
- **P0285:** MATLAB `findpeaks` option is written `MinPeakProminance`; the option is `MinPeakProminence`.
- **P0298:** “MALTAB” → “MATLAB.”
- **P0328:** “Bethlehem R a. I et al.” has corrupted author initials; verify the bibliographic author string (the cited author is commonly listed as Bethlehem RAI et al.).
- **P0537:** “artefactual devations” → “artefactual deviations.”
- **P0030:** “On shorter times scales” → “On shorter time scales.”

## Coverage

Reviewed the full extracted manuscript text through P0541, including all main-text paragraphs, table cells and captions, supplement captions, and bibliography; separately checked `manuscript-review/work/tables.txt`. The paired effect-size estimator and ICC notation need analysis-output verification. Figure and panel cross-references were left to the parent review as requested.
