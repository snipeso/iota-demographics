# Candidate omissions in statistical methods

Compared the current manuscript snapshot (`manuscript-review/work/omissions_snapshot/manuscript.txt`) with the current executable analysis scripts. These are candidate additions only; the first two are material choices that are not fully specified in the manuscript. Exact paragraph IDs refer to the current snapshot.

## 1. Age-matching procedure for the pooled sex comparison

- **Manuscript location / current coverage:** Results [P0079], quote: “we age-matched male and female participants across both datasets, and performed unpaired t-tests between sexes”. This reports the matching generally, but not the rule or whether controls could be reused.
- **Code evidence:** `scripts4_Analysis/Stats2_Minor.m:24-27` passes detected-peak participants to `match_participants`, using males as the patient group, `ControlSex=false`, and `MaxAgeGap=2`. `functions/general/match_participants.m:14-17,42-57` visits the male participants in `Subgroup` order, selects the nearest-age control, rejects a match if the age gap exceeds 2 years, and removes each selected control from the available pool (no reuse).
- **Why material:** This defines the tested sample (and therefore the reported N and unpaired t-test), and makes clear that age matching was greedy nearest-neighbor matching without replacement rather than a paired or model-adjusted comparison.
- **Suggested factual addition:** In Methods, describe the pooled sex comparison as greedy nearest-age matching without replacement, with a maximum age difference of 2 years; note that sex was not an additional matcher constraint because the male and female pools themselves defined the groups. Results can retain the reported N.
- **Confidence:** High.

## 2. Backward AIC selection and cycle exclusions for the cycle-power mixed model

- **Manuscript location / current coverage:** Results [P0073], quote: “we used linear mixed effects models to disentangle these effects with the following equation: CustomPower_Iota ~ CycleIdx * Bandwidth + REMDur * Bandwidth + Age + Lab + (1|Participant) + (1|Participant:Recording).” The equation names the final fixed/random structure and the paragraph defines bandwidth and z-scoring, but it does not say that interactions were selected by backward AIC or that the first cycle and records lacking bandwidth were excluded.
- **Code evidence:** `scripts4_Analysis/Stats3_MixedModels.m:92-109` retains finite band power, drops `CycleIdx == 1`, requires finite iota bandwidth, codes narrowband as bandwidth ≤ `SplitBandwidthValue` (6 Hz), and invokes interaction selection. `functions/stats/select_lme_interactions.m:36-74` fits the full interaction model with ML, iteratively removes the interaction whose removal most improves AIC until no removal improves it, and fits the final selected model without specifying `FitMethod`. MATLAB [`fitlme` documentation](https://www.mathworks.com/help/stats/fitlme.html) states that this defaults to ML, so the final fit is also ML; the helper's comment at lines 15 and 72 incorrectly says it is refit with REML. `scripts4_Analysis/Stats3_MixedModels.m:80-82` identifies the candidate interaction terms and participant/recording random intercepts.
- **Why material:** The analysis sample and the reported model structure depend on outcome-dependent exclusions and data-driven fixed-effect selection. Reporting only the printed model formula can make it appear prespecified and obscures why early cycles are absent.
- **Suggested factual addition:** In Methods near the cycle definition/model paragraph, state that the first cycle was excluded; only finite cycle power and an observed REM iota bandwidth were analyzed; and candidate bandwidth interactions with cycle index and REM duration were pruned by backward AIC using maximum-likelihood fits. The final selected model is also fit by ML in the current code (the helper's REML comment does not match the `fitlme` default). The current Results already gives the predictors, 6-Hz threshold, and random effects, so those need not be duplicated.
- **Confidence:** High.

## 3. FDR comparison families for the REM-versus-non-REM supplementary tests

- **Manuscript location / current coverage:** Methods [P0307], quote: “Correction for multiple comparisons was done with False Discovery Rate (FDR) correction”. Suppl. Table 1 caption [P0436] says correction was over “all comparisons”; the Suppl. Table 2 and 3 captions [P0470, P0502] do not specify the family. Results [P0056] points readers to all three tables.
- **Code evidence:** `scripts4_Analysis/Stats2_Minor.m:458-468` loops separately over periodic power, log power, and peak amplitude, forming one band-by-non-REM-stage p-value matrix for each metric. Lines 473-489 apply BH-FDR to all cells of that matrix and then reshape adjusted p-values to the table.
- **Why material:** The scope of the family determines the adjusted values; the code uses a separate family for each metric, not one family pooling all three tables. This is inferable from Table 1’s “all comparisons” wording but is not explicit for Tables 2–3 or in the general statistics description.
- **Suggested factual addition:** State once in Methods (or consistently in all three captions) that BH-FDR was applied separately within each metric table across all band-by-stage REM-versus-non-REM comparisons.
- **Confidence:** High.

## Reviewed and not raised as omissions

- Participant-level night selection and the multi-night prevalence/night-to-night subsets are stated in Methods [P0252-P0253]. The 0.5-year age-gap rule for selecting two sessions is not stated in the current manuscript; P0052 reports reliability thresholds but not the session-pairing rule. I did not include this as a candidate finding here; root is handling it separately.
- The main night-to-night topography result already states Fisher-z handling and 10,000 random re-pairings in Results [P0085]; Methods [P0311] also states the one-sided permutation design and permutation count. The code’s implementation seeds the RNG and rejects self-pairings (`scripts4_Analysis/Stats2_Minor.m:267-298`); this does not rise to a separate major omission.
- Twin ICC filtering/zero coding, the ACE/AE/CE comparison, topography correlation, Welch test, and Falconer estimates are covered in Methods [P0312-P0314] and Results [P0091-P0094].
