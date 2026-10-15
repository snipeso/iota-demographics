# IotaDemographics V3.2 error review

Reviewed 13 October 2026. Source: [IotaDemographics_V3.2.docx](</Users/sophia/Library/CloudStorage/Dropbox/Research/Publications and Presentations/Sleep/Papers/IotaDemographics/Version3/IotaDemographics_V3.2.docx>).

This report covers substantive mistakes, incorrect figure references, citation problems, spelling, technical terminology, and internal inconsistencies. It excludes style and clarity advice. The source manuscript and analysis code were not modified.

Search in Word for the text after **Find**. Paragraph IDs refer to the saved [text extraction](/Users/sophia/Documents/Code/iota-demographics/manuscript-review/work/manuscript.txt); they are supplementary locators, not Word line numbers.

**Confirmed** means the contradiction, wrong reference, or typo is directly verifiable. **Code mismatch** means the description disagrees with current executable source. **Verify** means the correction depends on original analysis outputs or data. Current code alone cannot establish which revision produced the manuscript's numerical results.

## General issues worth addressing first

- **Suppl. Figure 4.11B's outlier explanation is reversed** relative to both its curves and the mathematics (S05).
- **The transition-test sample differs from the stated amplitude-filtered sample** in current code (M07). The reported paired effect sizes also differ from the current estimator (M10; requires output verification).
- **Twin counts and the fitted model set conflict within the paper** (R07–R08), and the sex coefficient's contrast is reversed (R06).
- **Several figure references retain old numbering**, and Suppl. Figure 1.2's caption mislabels panels C–G (R05, D01, M06, S01–S04).
- **Two Table 1 citations have no bibliography entries** (B01–B02). The ICC criteria also misstate the cited source's cutoff (M09).
- **Age bounds need reconciliation:** 7–70 in the text versus 8–70 in Table 1, plus Zurich upper-bound discrepancies (A01). Some differences may reflect rounding.

## Title page and affiliations

**T01 — Confirmed spelling error.**

**Find:** “Faculty of Health Sciences and Medcine” (P0011).

Change **Medcine → Medicine**.

## Abstract

**A01 — Verify: inconsistent age bounds.**

**Find:** “individuals 7 to 70 years old” (P0030); Table 1's Total row gives “8-70” (P0233).

The final sample is also described as 7–70 in Introduction P0039, Discussion P0098, and Methods P0252, but Table 1's total and dataset rows have a minimum of 8. For Zurich, Methods says “between 7 and 26 years old” (P0240), and Results says “Zurich: < 26 y.o.” (P0076), while Table 1 includes ages up to 27 in Zurich 2019b and Zurich 2020.

**Rounding follow-up, 14 October 2026:** The table generator uses nearest-integer `round` for both minimum and maximum ages ([Stats1_Demographics.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats1_Demographics.m:214)), including the Total row at line 230. The saved [DatasetOverview_Table.csv](</Users/sophia/Library/CloudStorage/Dropbox/Research/Publications and Presentations/Sleep/Papers/IotaDemographics/Figures/MATLAB/Stats/DatasetOverview_Table.csv>) reproduces the manuscript's ranges and counts. In the source [Metadata_Children_Sleep.csv](</Users/sophia/Library/CloudStorage/Dropbox/Research/Critical data/Metadata_Children_Sleep.csv>), EmoReact (Zurich 2013) contains an age of **7.83**; the next-lowest distinct age is **8.742465753**, which rounds to 9. Its exported range starts at 8, strongly supporting 7.83 being the source of this rounded lower limit. Rebound (Zurich 2019b) has source ages **21.8046914–26.6316215**, consistent with its exported **22–27** range. These source ages and the actual formatting rule strongly support rounding as the explanation for the 7-versus-8 discrepancy and the displayed upper bound of 27. The exact retained-sample metadata cache was not found locally, so the final unrounded extrema across all datasets remain unverified.

For ages expressed in completed years, apply `floor` to **both** endpoints; 7.83 becomes 7 and 26.63 becomes 26. For an enclosing integer interval instead, use `floor(min(age))` and `ceil(max(age))`, and identify those as rounded outward bounds. Decimal extrema also avoid this distinction. Do not change the actual continuous ages used in analyses. The strict **< 26** claim still requires correction or verification: an age of 26.63 is not below 26, even if described as 26 in completed years.

**Implementation follow-up, 14 October 2026:** At the user's request, the participant-table code now applies `floor` to minimum ages and `ceil` to maximum ages, for both per-dataset rows and the Total row. The saved CSV and manuscript table have not been regenerated; this requires the retained-sample metadata cache.

**A02 — Confirmed word error.**

**Find:** “On shorter times scales” (P0030).

Change **times scales → time scales**.

### Teaser

No substantive error retained from this check.

## Introduction

No additional substantive error retained. The age-range issue is A01.

## Results

### Iota band limits

No substantive error retained from this check.

### Iota stability across measurements

No additional substantive error retained. ICC issues are listed under Statistics (M08–M09).

### Iota specificity to REM sleep

**R01 — Confirmed: the caption's custom-band formula doubles the stated width.**

**Find:** “individual peak frequency ± peak bandwidth” in Figure 3B's caption (P0061).

Methods P0294 defines **peak frequency ± bandwidth/2**, also implemented by [bandtable2struct.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+utils/bandtable2struct.m:38). The caption implies twice that width. Change it to **individual peak frequency ± half the peak bandwidth**.

**R02 — Confirmed: variable-length normalized bouts are described as fixed five-minute bouts.**

**Find:** “peaks in the middle of the REM bout (5 min of continuous REM sleep)” (P0059).

Figure 3D's middle panel combines bouts of varying lengths of at least five minutes, normalized to ten bins (P0301). Its x-axis is normalized time; the caption also says “all lengths > 5 min.” Replace the fixed-duration description with **REM bouts of at least 5 min**.

#### Wake iota vs REM iota

**R03 — Confirmed spelling error.**

**Find:** “35-40 Hz REM oeak frequencies” (P0064).

Change **oeak → peak**.

### Age effects on REM sleep iota

#### REM cycle analysis

No additional substantive error retained.

#### Group differences on REM sleep iota activity

**R04 — Code mismatch: prevalence uses a binomial generalized mixed model.**

**Find:** “we conducted linear mixed effects models separately for the two datasets” (P0076).

Continuous peak outcomes use `fitlme`; prevalence uses `fitglme(..., 'Distribution', 'Binomial')`. See [Stats3_MixedModels.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats3_MixedModels.m:245), especially lines 263–266. Identify prevalence as a **binomial generalized linear mixed model**; its coefficients have a different scale from the continuous-outcome LME coefficients. Statistics P0309 likewise mentions only linear mixed models.

**R05 — Confirmed wrong panel.**

**Find:** “notably decreasing despite increasing across the whole dataset in Figure 4B” (P0077).

Figure 4B shows frequency; amplitude is **Figure 4C**. Change the reference to Figure 4C.

**R06 — Confirmed: the sex contrast label is reversed.**

**Find:** “female vs male: beta = -0.108” (P0078).

This is `Sex_m`, with female as the reference, so the coefficient is **male minus female**. Its negative sign agrees with the later finding of larger amplitudes in females. See [demographics_report.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats_disp/demographics_report.m:35) and [Stats3_MixedModels.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats3_MixedModels.m:257). Change the label to **male vs female** or **female as reference**; retain the negative sign if reporting `Sex_m`.

### Heterogeneity in iota topographies

No substantive error retained from this check.

### Iota in twin children

**R07 — Confirmed: twin count conflicts with the rest of the paper.**

**Find:** “including 19 monozygotic” (P0090).

19 MZ + 13 DZ means 32 pairs / 64 people. Introduction says 31 pairs (P0040), and Methods says 62 twins with 18 MZ + 13 DZ pairs (P0255). Amplitude ICC/SEM analyses also use 18 MZ pairs (P0091, P0093). Reconcile the sample; **18 MZ pairs** appears intended.

**R08 — Confirmed internal inconsistency, also supported by code: AC is not in the fitted model set.**

**Find:** “reduced models (AE, AC, CE)” (P0092).

Methods lists **ACE, AE, and CE** (P0313), precisely the models implemented by [fit_twin_ace.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats/fit_twin_ace.m:5). Remove **AC** unless an additional fit was performed and is missing from Methods/code.

**R09 — Confirmed: the DZ comparison points only to the MZ panel.**

**Find:** “stronger similarity within MZ compared to within DZ twins (Figure 6D)” (P0094).

Figure 6D contains MZ examples; Figure 6E contains DZ examples. Cite **Figure 6D–E** for the comparison.

**R10 — Confirmed spelling error in Figure 6's caption.**

**Find:** “Pearsons’s correlations” (P0096).

Change to **Pearson’s correlations**.

## Discussion

**D01 — Confirmed: wake topographies cited for a REM theta claim.**

**Find:** “whereas in REM sleep it is both frontal and occipital (Suppl. Figure 4.6)” (P0100).

Suppl. Figure 4.6 contains **wake** topographies. The **REM** maps are **Suppl. Figure 4.5**. Change this particular reference to 4.5; the preceding alpha sentence correctly cites both stages' figures.

**D02 — Confirmed spelling error.**

**Find:** “could have ben expected” (P0104).

Change **ben → been**.

## Methods

### Data

#### Zurich Children’s Hospital Dataset

**M01 — Confirmed: wrong expansion of AASM.**

**Find:** “American Association for Sleep Medicine (AASM)” (P0244).

The organization is the **American Academy of Sleep Medicine** ([AASM](https://aasm.org/)).

**Technical spelling:** “pop_eegfitnew()” (P0243) → **`pop_eegfiltnew()`**.

#### Netherlands Institute for Neuroscience Dataset

**Technical spelling:** “popo_interp()” (P0247) → **`pop_interp()`**.

#### Data subsets

The age-bound issue is A01; the transition sample mismatch is M07.

#### Bern Twins Dataset

The conflicting Results count is R07.

#### Table 1

The two missing bibliography entries are B01–B02.

### Preprocessing: artefact rejection and spectral power calculation

**M02 — Code mismatch: the clean-neighbor requirement is two, not one.**

**Find:** “at least 1 clean neighbor” (P0263).

The active hole check defaults to **two** clean neighboring channels ([find_holes.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/+utils/find_holes.m:6)), and an epoch is rejected if this check detects a hole, through [remove_bad_epochs_and_channels.m](/Users/sophia/Documents/Code/iota-demographics/functions/eeg/remove_bad_epochs_and_channels.m:28). Edge channels are exempt as described. Change **1 → 2** if this implementation matches the analysis run.

#### 1st artefact rejection: time-domain

**M03 — Code mismatch: muscle thresholds apply to a power envelope.**

**Find:** “bandpass filtering the EEG between 20–45 Hz” (P0269).

The implementation takes the **squared magnitude of the Hilbert transform** before smoothing and thresholding ([timeband.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/+eeg/timeband.m:10), called by [muscle_bursts.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/+detect/muscle_bursts.m:13)). Thresholding the signed bandpassed EEG is a different procedure. Specify the **20–45 Hz power envelope**, smoothed over 0.2 s, with the stated 100×/20× median thresholds.

The accompanying “pop_eegplotnew()” name is also wrong: these filters use **`pop_eegfiltnew()`**.

**Verify the unit typo:** “0.1 miV” (P0267) is not a valid unit. Code uses 0.1 in the EEG data's units ([flatishlines.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/+detect/flatishlines.m:5)). If those data are in µV, as implied by the neighboring large-amplitude threshold description, write **0.1 µV**. Do not silently replace it with 0.1 mV, which is 1,000 times larger.

#### Spectral power and spectral parametrization (specparam)

**Confirmed text typo:** “per20 or 30 s segment” (P0273) → **per 20 or 30 s segment**.

#### 2nd artefact rejection: spectral-domain

**M04 — Confirmed rule-description error: the cutoff is two-sided.**

**Find:** “by z > 10” (P0278).

The implementation ([linear_outlier_detector.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+utils/linear_outlier_detector.m:28)) and Suppl. Figure 4.12's explicit algorithm (P0537) use **`abs(z) > 10`**. Write **|z| > 10**, since outliers on both sides of the fitted relation are rejected. Correct the later “threshold of z > 10” phrase in that caption too.

**M05 — Confirmed figure-reference error.**

**Find:** “aperiodic offset outside −1 to 5 (Suppl. Figure 4.12D)” (P0278).

The sentence describes all four diagnostic measures, shown in **4.12A–D**. D alone shows R². Cite **Suppl. Figure 4.12A–D**.

#### (The absence of) ICA artefact rejection

No substantive error retained from this check.

### Analysis

#### Channel averaged spectral peaks

**M06 — Confirmed wrong example panel.**

**Find:** “half-merged with beta peaks (e.g. Figure 4F)” (P0285).

Figure 4F is transition timing versus age. The broadband spectral examples are **Figure 4E**, bottom row. Change to Figure 4E.

**Technical spelling:** “MinPeakProminance” in the stated MATLAB `findpeaks` options (P0285) → **`MinPeakProminence`**. The project parameter variable is misspelled, but the actual MATLAB option in [peaks.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+detect/peaks.m:5) is `MinPeakProminence`.

#### Maximum spectral peaks

No substantive error retained. The code does require four supporting channels in addition to the candidate, as described.

#### Custom band power

The Figure 3 caption's differing bandwidth formula is R01.

#### REM band transitions

**M07 — Code mismatch: paired transition tests omit the stated amplitude cutoff.**

**Find:** “only the subset with peaks > .30” and “when comparing transitions into and out of REM sleep (Figure 3D)” (P0253).

The plotted curves apply the cutoff ([Figure3_BandSpecificity.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Figure3_BandSpecificity.m:70)). The inferential onset/offset comparisons underlying P0058 first create an amplitude-filtered `ValidPair`, then immediately overwrite it with a mask requiring only finite midpoints ([Stats2_Minor.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats2_Minor.m:396), particularly lines 405–407).

The current test consequently includes successful fits from lower-amplitude peaks. Check the version that produced the reported statistics. Either describe the inferential sample separately from the plotted sample, or restore the intended cutoff and update affected results. This is a verified code/description mismatch, not proof that the existing numbers are wrong.

**Confirmed spelling:** “MALTAB” (P0298) → **MATLAB**.

#### REM band trajectory, within bouts

The fixed-duration description in Results is R02.

#### REM measures per sleep cycle

No substantive error retained from this check.

#### Topography type classification

No substantive error retained from this check.

### Statistics

**M08 — Confirmed incorrect ICC notation.**

**Find:** “intraclass correlation coefficients (ICC[1,A])” (P0310).

Night-to-night code requests `A-1`, an absolute-agreement, single-measure ICC ([Stats2_Minor.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats2_Minor.m:165); [ICC.m](/Users/sophia/Documents/Code/iota-demographics/functions/external/ICC.m:9)). Conventional notation is **ICC(A,1)**. This is separate from the twin **ICC(1,1)**, correctly described in P0312.

**M09 — Confirmed: the cited ICC classification boundary is wrong.**

**Find:** “.5-.7 is moderate, .7-.9 is good” (P0310).

[Koo and Li (2016)](https://pubmed.ncbi.nlm.nih.gov/27330520/) use **0.75**, not **0.70**, as the moderate/good boundary. Correct the ranges to **0.50–0.75** and **0.75–0.90**.

**M10 — Verify: reported paired effect sizes differ from the current estimator.**

**Find:** “Effect sizes are provided as Cohen’s d” (P0308), then “t = 15.13, p < .001, d = 1.11, N = 286” (P0058).

Current [paired_ttest.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats/paired_ttest.m:100) calls [cohenD.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats/cohenD.m:49), using the standard deviation of paired differences: **d_z = t / √N**. Those reported values give approximately **0.895**, rather than 1.11. The offset comparison **t = 10.04, N = 210** gives approximately **0.693**, rather than 0.81. Many supplementary paired-test effects likewise differ from current d_z.

Different paired standardizers can yield different valid effects, so this is not an arithmetic-error verdict. Repository history contains an earlier estimator: revision `9dcf390e49b03f509ad8fc293d51f338e73dd2bf` selects `hedgesg` and calculates it through `hedgesG.m` / `mes(..., 'hedgesg', 'isDep', 1)`. Commit `5e2b40c9712679f1886bcb486ee510a007ac0ca4` switches to `cohenD`.

Confirm the estimator in the manuscript's saved outputs and align the **method label, numerical values, and released code**. If the values are earlier Hedges' g, calling them Cohen's d is wrong; if current d_z is intended, regenerate the values. The historical run was unavailable to establish which correction applies.

**Cohen's d follow-up, 14 October 2026:** The user selected Cohen's d for standardized mean-difference outputs. A fresh audit confirms that all implemented branches of `paired_ttest` use paired **d_z = mean(difference)/SD(difference)**, and `unpaired_ttest` uses **pooled-SD Cohen's d**. Their `Stats.d` and `Stats.cohenD` fields agree, and `stat_fragment` prints `Stats.d`. Active main-analysis and twin-analysis/reporting code contains no Hedges' g calculation or `mes` call; the vendored legacy effect-size toolbox remains present but is not called by these outputs. `Stats2_Minor` recomputes the paired effect sizes for its text and all three supplementary comparison CSVs from the current helper; `Stats1_Demographics` and `Figure5_TopographyVariants` recompute their unpaired outputs from the current helper. No estimator change was needed. Regeneration of saved outputs and manuscript values remains for the user's rerun. Existing Cohen's d and paired/unpaired t-test tests were inspected; the sandboxed MATLAB launch exited without diagnostics and the request to retry outside the sandbox was declined, so MATLAB runtime validation was not completed.

### Further discrepancies found during the Methods-omissions pass

The following three entries were added from the latest saved manuscript. Their relevant Methods paragraphs are unchanged from the first review.

**M11 — Code mismatch: transition interpolation can span longer gaps than described.**

**Find:** “Missing intervals of ≤ 1 min were filled with linear interpolation” (P0296).

In [Analysis6_Transitions.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis6_Transitions.m:329), `MaxGap` is `SmoothEpochs*2`, with `SmoothEpochs` representing one minute. [MATLAB defines MaxGap](https://www.mathworks.com/help/matlab/ref/fillmissing.html) as the separation between valid points surrounding a gap, so the code allows a **two-minute bounding-point separation**. For internal gaps this can fill five missing 20-s epochs (100 s of missing data) or three missing 30-s epochs (90 s), exceeding the stated one-minute limit.

Check the setting used for the analysis run and reconcile the description or implementation. This matters because interpolation precedes transition selection and its missing-data check.

**M12 — Code mismatch: the normalized REM trajectory uses ten interpolated points, not ten bin averages.**

**Find:** “Each bout of varying length was then averaged into 10 bins” (P0301).

[Analysis6_Transitions.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis6_Transitions.m:265) uses `interp1` to sample each bout at ten equally spaced locations from its first to last point. It does not partition the bout and average all observations in each bin. These procedures can produce different curves. If this code generated Figure 3D's middle panel, describe **linear interpolation at ten equally spaced points in normalized time**. The figure caption's “10 quantiles” should also match that procedure. The separate cycle-power averages are unaffected by this plotting construction.

**M13 — Code mismatch requiring numerical-output verification: the cycle predictors are not z-scored in the active model path.**

**Find:** “both of which were z-scored” after the definitions of REMDur and CycleIdx (P0073).

The cycle table stores cycle index as a raw integer and REM duration in minutes ([Analysis4_PowerByCycles.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis4_PowerByCycles.m:138)). The modeling code passes these values through directly; only Age is explicitly centered ([Stats3_MixedModels.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats3_MixedModels.m:94), particularly lines 99–109). [select_lme_interactions.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats/select_lme_interactions.m:38) fits that table without adding predictor standardization.

Confirm whether the saved manuscript model used raw or standardized predictors. This changes coefficient units and numerical estimates. Align the statement, reported coefficients, and released code with that run; current code alone does not identify which scaling produced the existing reported numbers.

## Acknowledgements

No substantive error retained from this check.

## Bibliography

**B01 — Confirmed missing Table 1 reference.**

**Find:** “Krugliakova et al. (2020)” in the Zurich 2019b row (P0181).

The bibliography contains Krugliakova **2022** (P0353), a different paper, but no 2020 entry. The likely intended source is *Changes in cross-frequency coupling following closed-loop auditory stimulation in non-rapid eye movement sleep*, DOI **10.1038/s41598-020-67392-w** ([primary article record](https://pubmed.ncbi.nlm.nih.gov/32606321/)). Add it if it is the intended dataset source. Keep the separate 2022 citation in P0241 where appropriate.

**B02 — Confirmed missing Table 1 reference.**

**Find:** “Christensen et al. (2019)” in the Amsterdam 2017 row (P0229).

No Christensen 2019 entry appears in the bibliography. A plausible intended source is *Data-Driven Analysis of EEG Reveals Concomitant Superficial Sleep During Deep Sleep in Insomnia Disorder*, DOI **10.3389/fnins.2019.00598** ([primary article](https://www.frontiersin.org/journals/neuroscience/articles/10.3389/fnins.2019.00598/full)). Add it after confirming the intended dataset source.

**Confirmed author-initial typo:** **Find:** “Bethlehem R a. I et al.” (P0328). Change the first author's initials to **RAI** (or **R. A. I.**, according to the reference format), as in the [primary article](https://www.nature.com/articles/s41586-022-04554-y).

## Supplementary Figures

### Suppl. Figure 1.2: Iota harmonics across sleep stages

**S01 — Confirmed: caption descriptions are assigned to the wrong panels; G is missing.**

**Find:** “C) Proportion of iota peaks detected which were multiples of a lower frequency peak” (P0399).

The figure has panels A–G. A and B match; the remainder is shifted:

| Actual panel | What the figure shows | Caption problem |
| --- | --- | --- |
| C | N2 lower-frequency peak versus REM iota frequency | No description. |
| D | Proportions of harmonics/nonharmonic peaks by stage and age | Described under C. |
| E | REM iota frequency versus other stages' iota frequencies | Described under D. |
| F | REM iota frequency: channel average versus maximum channel | Described under E. |
| G | Amplitudes: channel average versus maximum channel, plus missed peaks | Described under F; G omitted. |

Relabel the descriptions and add the actual C comparison. Results P0050's references to F and G match the figure itself.

### Suppl. Figure 4.2: Peak frequencies for all bands and all stages

**S02 — Confirmed obsolete main-figure reference.**

**Find:** “same as figure 5B” (P0508).

Figure 5B shows topography categories by age. The corresponding frequency-versus-age plot is **Figure 4B**.

### Suppl. Figure 4.3: Peak amplitude for all bands and all stages

**S03 — Confirmed reference to a nonexistent figure.**

**Find:** “Same as Figure 5-2” (P0510).

No Figure 5-2 exists here. The same grid layout is **Suppl. Figure 4.2**; the corresponding main iota amplitude plot is **Figure 4C**. Use the one intended.

### Suppl. Figure 4.4: Peak bandwidth for all bands and stages

**S04 — Confirmed reference to a nonexistent figure.**

**Find:** “see Figure 5-3” (P0512).

No Figure 5-3 exists here. The preceding amplitude grid is **Suppl. Figure 4.3**, and frequency color coding is described in **Suppl. Figure 4.2**. Replace the obsolete number with the intended current figure.

### Suppl. Figure 4.11: Preprocessing choices

**S05 — Confirmed major error: the averaging explanation is reversed.**

**Find:** “Averaging spectra across epochs and/or channels before log-transforming them reduces the impact of these artefactual outliers substantially” (P0534).

Panel B shows the opposite: **Mean → Log** is the high red curve strongly affected by outliers; **Log → Mean** is the lower blue curve, close to **Median → Log**. Averaging raw power gives very large values substantial weight; logarithms compress them before averaging.

Change the stated order to **log-transforming spectra before averaging them reduces the impact of these artefactual outliers**. This corrects panel B's explanation; it does not require changing the separate peak-detection procedure, which deliberately averages linear PSD before specparam.

**Technical spelling:** “EEGLAB’s function pop_ica” (P0534) → **`pop_runica`**, used by [eeglab_ica.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/eeglab_ica.m:21).

### Suppl. Figure 4.12: Specparam preprocessing from a single night

**S06 — Confirmed figure/text inconsistency: upper exponent cutoff 4 versus 4.5.**

**Find:** “A-D) Basic thresholds on specparam outputs (red lines)” (P0537); compare “aperiodic exponent outside 0.5 to 4.5” (P0278).

Panel A's upper red line is **4.0**. Methods and active [artiParameters.m](/Users/sophia/Documents/Code/iota-demographics/scripts2_PreprocessingBasic/artiParameters.m:65) specify **4.5**. Reconcile the plotted threshold with the actual run; update the figure if 4.5 was used.

**Confirmed spelling:** “artefactual devations” (P0537) → **artefactual deviations**.

The absolute-value cutoff inconsistency is M04.

## Review coverage and limits

- Read all 541 extracted paragraphs, including four tables, all captions, and bibliography. Inspected all six main figures and all 17 supplementary figures; rendered the full DOCX and checked all page overviews against the extraction.
- Compared preprocessing, peak extraction, custom bands, transitions, sleep cycles, topographies, mixed models, ICCs, and twins against active source in `iota-demographics`, `eeg-oscillations`, and `sleep-prep`. Historical code was used for the effect-size provenance check.
- Screened citation metadata/relevance throughout. All 52 distinct Zotero author/year pairs resolve in the bibliography; the two missing Table 1 references are manually written citations outside those fields. Checked primary sources for suspect citations and targeted factual questions.
- Wong et al. (2026) could not be checked in full because the preprint full text was inaccessible. Its wake-versus-REM alpha-frequency support remains unverified; absence of that comparison from the accessible abstract was not treated as proof of an irrelevant citation.
- Raw EEG, analysis caches, and the separately mentioned full model-output files were unavailable in the supplied repositories. Numerical results were not regenerated. Effect-size and historical transition-sample questions remain verification items.
- No t/p discrepancy was retained merely because an adjusted p differs from an unadjusted t-distribution calculation: supplementary table code explicitly applies FDR correction.
