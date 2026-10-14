# IotaDemographics V3.2 major Methods omissions

Reviewed 13 October 2026 against the latest saved IotaDemographics_V3.2.docx and current executable code. This is separate from the [mistake report](/Users/sophia/Documents/Code/iota-demographics/manuscript-review/IotaDemographics_V3.2_review.md). It lists important missing methodological details, including some partially disclosed in Results or captions. Routine implementation choices are omitted.

**Highest priority:** the stage/channel clean-data threshold (O03), smoothing of illustrative timecourses (O05), first-cycle exclusion (O06), and AIC selection of model interactions (O09).

Each **Find** quotation is searchable in Word. Paragraph IDs refer to the [latest saved-text snapshot](/Users/sophia/Documents/Code/iota-demographics/manuscript-review/work/omissions_snapshot/manuscript.txt), which preserves the version reviewed. Methods text was unchanged from the first review; the main text and Figure 3 caption had been edited. The source manuscript and code were not modified.

These are verified behaviors of the current source, not confirmation of which revision generated the reported numerical results. Suggested additions should describe the actual analysis run. Where a detail belongs naturally in a caption or Results, it need not be repeated throughout Methods.

## Methods — Data

### Data subsets

**O01 — Which two recordings entered the night-to-night analyses.**

**Find:** “When comparing night-to-night differences, only participants with at least two nights were used” (P0253).

**Missing detail:** The code uses **one pair per participant**, chosen as the first eligible pair in session order, with a **recorded-age difference of at most 0.5 years**. It does not use every possible pair for participants with three or more nights. This pairing rule is absent from Methods and the reliability Results/captions.

**Why it matters:** It defines the reliability sample and its separation in age; different pairs could produce different consistency estimates.

**Evidence:** [match_sessions.m](/Users/sophia/Documents/Code/iota-demographics/functions/general/match_sessions.m:11), particularly lines 20–31; [adjust_metadata.m](/Users/sophia/Documents/Code/iota-demographics/functions/general/adjust_metadata.m:8); called by [Figure2_NightConsistency.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Figure2_NightConsistency.m:40) and [Stats2_Minor.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats2_Minor.m:25).

**Possible addition:** “For night-to-night analyses, one pair per participant was selected as the first eligible pair in session order with a difference in recorded age of no more than 0.5 years.”

This is a metadata-age criterion. An exact elapsed-time statement would additionally require recording dates.

## Methods — Preprocessing: artefact rejection and spectral power calculation

### 1st artefact rejection: time-domain

**O02 — Filtering applied specifically to the artefact-detection copy.**

**Find:** “Artefacts 1-3 were detected with Cz reference” (P0270).

**Missing detail:** Before the time-domain detectors, a copy of the EEG is **high-pass filtered at 0.5 Hz and filtered to suppress mains noise at 50 Hz**. The original analysis EEG does not receive those additional filters through this detection branch. The dataset paragraphs describe the low-pass/downsampling of the analysis EEG, but not these detection-only operations.

**Why it matters:** The detectors' thresholds apply to a differently filtered signal; this affects which data are called artefactual and prevents readers from assuming the spectral-analysis EEG received the same high-pass/notch filtering.

**Evidence:** [automatically_detect_artefacts.m](/Users/sophia/Documents/Code/iota-demographics/functions/eeg/automatically_detect_artefacts.m:10); the analysis EEG is separately masked and average-referenced in [light_eeg_preprocessing.m](/Users/sophia/Documents/Code/iota-demographics/functions/eeg/light_eeg_preprocessing.m:21). The 50-Hz setting is in [commonParameters.m](/Users/sophia/Documents/Code/iota-demographics/commonParameters.m:26).

**Filter settings checked 14 October 2026:** The high-pass call is `pop_eegfiltnew(EEG, 0.5, [])`, using its default zero-phase Hamming-windowed sinc FIR filter and automatic order. In the installed EEGLAB implementation, 0.5 Hz is the passband edge; the transition is approximately 0–0.5 Hz and the −6 dB cutoff approximately 0.25 Hz. The mains filter is a Kaiser-window FIR designed with `kaiserord`/`fir1`, with a 48–52 Hz stopband and transition bands at 46–48 and 52–54 Hz, applied forward and backward using `filtfilt`. Its design also includes higher multiples of 50 Hz where sampling permits; at the configured 200-Hz sampling rate only the 50-Hz notch is included. See [line_filter.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/+eeg/line_filter.m:11) and [pop_eegfiltnew.m](/Users/sophia/Documents/Code/External/eeglab2025.1.0/plugins/firfilt/pop_eegfiltnew.m:231).

**Possible addition:** “Time-domain artefact detection operated on a copy of the EEG filtered using a zero-phase Hamming-window FIR high-pass filter (0.5-Hz passband edge) and a Kaiser-window FIR notch filter (48–52-Hz stopband), the latter applied forward and backward. These additional filters were not applied to the EEG used for spectral analysis.”

## Methods — Analysis

### Channel averaged spectral peaks / Maximum spectral peaks

**O03 — Ten clean minutes are required for each stage-specific channel spectrum.**

**Find:** “untransformed PSD from all segments of a given sleep stage and channel were averaged” (P0289).

**Missing detail:** A channel's stage-specific spectrum is excluded if it has **less than ten minutes of clean data in that stage**. This applies separately to wake and each sleep stage, rather than only the whole-night REM inclusion criterion given in P0251. The channel-averaged overview also requires sufficient data in the relevant stage.

**Why it matters:** This determines whether a channel/stage can supply a peak, and explains why samples and contributing channels differ across stages. Ten minutes of clean REM somewhere in a recording does not guarantee that every channel has an eligible REM spectrum, or that any other stage is eligible.

**Evidence:** [Analysis3_DetectMaxPeaksByBand.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis3_DetectMaxPeaksByBand.m:71) and lines 96–100; [average_stages.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+utils/average_stages.m:24), particularly lines 30–34; [Analysis2_DetectAveragePeaks.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis2_DetectAveragePeaks.m:65).

**Partial-epoch handling checked 14 October 2026:** The threshold counts valid whole channel–epochs, not clean seconds within partially contaminated epochs. Sample-level artefact flags are aggregated using `max`, so any flagged portion marks that channel's entire 20- or 30-s epoch as artefactual ([resample_matrix.m](/Users/sophia/Documents/Code/sleep-prep/+sprep/resample_matrix.m:34)). Independently, the PSD calculation sets a channel's entire epoch spectrum to NaN if any sample in that channel–epoch is NaN ([compute_power_on_epochs.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/compute_power_on_epochs.m:40)). The stage threshold therefore requires at least 30 valid 20-s epochs or 20 valid 30-s epochs per channel; they need not be consecutive. Partly rejected epochs contribute nothing for that channel, while other channels can remain eligible unless a subsequent rule rejects the whole epoch.

**Separate recording-level rule:** [Analysis1_AssembleMetadata.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis1_AssembleMetadata.m:70) first averages valid periodic spectra across channels using `mean(..., 1, 'omitnan')`, then counts REM epochs with a non-NaN channel-average value. Thus an epoch can count toward recording inclusion even when some channels are rejected. A recording with exactly ten minutes of REM and one partly contaminated epoch in one channel can remain included if other channels preserve that epoch and later quality rules do not reject it globally. The affected channel nevertheless fails the separate ten-minute stage-spectrum threshold. Recording inclusion does not guarantee sufficient stage data for every channel or a detected peak.

**Possible addition:** “Stage-specific channel spectra required at least ten minutes of retained, artefact-free epochs in the relevant sleep stage (30 epochs of 20 s or 20 epochs of 30 s), assessed separately for each channel; an artefact affecting any portion of a channel's epoch excluded that entire channel–epoch.”

### Maximum spectral peaks

**O04 — Failed peak candidates trigger a search through the remaining candidates.**

**Find:** “For the maximum peak to be considered a true iota peak” (P0290).

**Missing detail:** Candidates are tested in descending amplitude order. If the strongest candidate fails the support criterion, the next is tested, continuing until one passes or no candidate remains. The recording is not automatically assigned “no peak” after its strongest candidate fails.

**Why it matters:** The fallback can change both detection prevalence and which frequency/amplitude is reported. It is part of the core detection algorithm, not merely implementation housekeeping.

**Evidence:** [peaks_by_band_by_stage.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+detect/peaks_by_band_by_stage.m:82), especially the loop at lines 84–96.

**Possible addition:** “Candidates were tested in descending amplitude order; when a candidate failed the support criterion, the next candidate was tested until one passed or none remained.”

### Custom band power — illustrative timecourses

**O05 — Figures 3B and 5G use substantial smoothing beyond the transition procedure.**

**Find:** “providing a timecourse for each custom band” (P0294); also Figure 3's caption, “Traces were smoothed with a 10 min moving median and additional .” (P0061).

**Missing detail:** Current Figure 3B code applies a **30-epoch moving median followed by 50-epoch LOESS**. For its 20-s example these correspond to **10 min and 16 min 40 s**. The latest caption has added the median but leaves the second operation unfinished. Methods describes a separate **1-min moving mean** for transitions, which does not describe Figure 3B.

Figure 5G uses the same 30-epoch median and 50-epoch LOESS, then restores the original missing-value mask and fills gaps with `MaxGap = 10` sample intervals. Its caption does not specify these steps. The gap bound is **200 s between bounding valid samples for 20-s epochs**, or **300 s for 30-s epochs**, using MATLAB's definition of [MaxGap](https://www.mathworks.com/help/matlab/ref/fillmissing.html).

**Why it matters:** These operations can alter the apparent width, timing, continuity, and synchrony of the plotted bouts. They warrant disclosure because the illustrations are used to discuss temporal dynamics. They are plotting operations; the cycle-power table and transition statistics are produced through other code paths.

**Evidence:** [Figure3_BandSpecificity.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Figure3_BandSpecificity.m:418); [Figure5_TopographyVariants.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Figure5_TopographyVariants.m:543).

**Possible addition if retaining the current code:** “Illustrative whole-night timecourses were smoothed with a 30-epoch moving median followed by 50-epoch LOESS. In Figure 5G, the original missing-data mask was then restored and gaps spanning at most ten sample intervals were filled linearly.” The Figure 3B caption can give its exact durations. If the plotting code is changed following our smoothing discussion, describe the final operations instead.

### REM measures per sleep cycle

**O06 — The cycle-power mixed models exclude the first sleep cycle.**

**Find:** “REM duration was quantified within sleep cycles for Figure 3E and mixed effects models” (P0303); Results P0073 gives the model equation.

**Missing detail:** The mixed-model sample excludes **CycleIdx = 1** and requires finite cycle power and a defined REM iota bandwidth. Excluding the first cycle is not stated in Methods, Results, or the figure caption.

**Why it matters:** The reported cycle effect is estimated from cycles **2 onward**, which is consequential for interpreting an increase “across the night.” This exclusion should not be generalized to Figure 3E or Figure 4H: they have separate inclusion rules. Figure 4H's ten-minute REM and two-valid-cycle requirements are already in its caption.

**Evidence:** [Stats3_MixedModels.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats3_MixedModels.m:92), especially lines 94–96.

**Possible addition:** “The cycle-power mixed models included cycles 2 onward with finite custom-band power and a defined REM iota bandwidth.” Add the scientific reason for dropping cycle 1 if this was the analysis actually used; the code itself does not establish that reason.

### Topography type classification / topography construction

**O07 — How the topographies were computed, including their different channel set.**

**Find:** “Scoring topography type was done manually by author SS” (P0305).

**Missing detail:** Methods describes classification but does not explicitly define construction of the maps being classified. The custom maps average **epoch-level periodic power in each recording's stage-specific peak-defined band**, separately at each electrode. They include **all retained EEG channels, including edge channels**, rather than restricting the map to the core peak-search channels or the ten channels used for band timecourses.

**Why it matters:** Readers need to know whether maps depict peak amplitudes, canonical-band power, or custom-band power, and why residual edge-channel activity can appear despite edge exclusion in peak detection. P0281 partly conveys that distinction, and captions name custom power, but a single construction sentence would supply the applied measurement definition.

**Evidence:** [Analysis5_Topographies.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis5_Topographies.m:65), particularly lines 78–85; frequency bounds from [bandtable2struct.m](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+utils/bandtable2struct.m:35).

**Possible addition:** “Custom-band topographies were calculated by averaging epoch-level periodic power within each recording's peak-defined band across clean epochs of the corresponding stage, separately for every retained EEG channel, including edge channels.”

## Methods — Statistics

**O08 — The age-matching rule for the pooled sex comparison.**

**Find:** “between subjects unpaired t-tests” (P0308); Results P0079 says “we age-matched male and female participants across both datasets.”

**Missing detail:** The pooled comparison first restricts to participants with a detected REM iota peak, then matches men to the nearest-age available woman **without replacement**, accepting differences of **at most two years**. Unmatched men are excluded. “Age-matched” alone does not specify that tested sample.

**Why it matters:** Matching defines the participants entering the reported sex comparison and whether women can be reused. It is separate from the mixed models adjusted for age.

**Evidence:** [Stats2_Minor.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats2_Minor.m:27); [match_participants.m](/Users/sophia/Documents/Code/iota-demographics/functions/general/match_participants.m:42), especially lines 46–57.

**Possible addition:** “For the pooled sex comparison, participants with a detected REM iota peak were matched by nearest age without replacement, with a maximum age difference of two years; unmatched participants were excluded.”

**O09 — Interaction terms in the cycle models are selected using backward AIC.**

**Find:** “linear mixed effects models were used, each model provided in proximity to the reported results” (P0309); the equation is in Results P0073.

**Missing detail:** The code starts with bandwidth interactions with **cycle index** and **REM duration**, tests removing each interaction, removes whichever improves AIC most, and repeats until no removal improves AIC. Main effects and the random-effects structure are retained. Candidate models are fitted by **maximum likelihood**.

**Why it matters:** A printed model equation does not disclose that interaction inclusion was selected using the data. Selection affects the interpretation of retained interactions and their reported significance. Verify that the manuscript's displayed equation is the selected model actually used for its output.

**Evidence:** [Stats3_MixedModels.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats3_MixedModels.m:80) and lines 107–109; [select_lme_interactions.m](/Users/sophia/Documents/Code/iota-demographics/functions/stats/select_lme_interactions.m:36), particularly lines 41–74.

**Possible addition:** “Bandwidth interactions with cycle index and REM duration were selected by backward elimination using AIC from maximum-likelihood fits, retaining all main effects and the random-effects structure.”

**Fit-method detail:** The helper's comments say REML for the final refit, but the executable final call omits `FitMethod` and therefore uses [MATLAB's ML default](https://www.mathworks.com/help/stats/fitlme.html). The Methods addition should describe the actual fit used for the reported output.

**O10 — Which comparisons belong to each FDR correction family.**

**Find:** “Correction for multiple comparisons was done with False Discovery Rate (FDR) correction” (P0307).

**Missing detail:** For Suppl. Tables 1–3, BH-FDR is applied **separately for each metric**, across all five bands × four REM-versus-other-stage contrasts: up to **20 tests per table**, not one family pooling all three tables. Figure 5C likewise corrects all topography-category pairwise comparisons **separately for each peak measure**.

**Why it matters:** The correction family determines the adjusted p values and significant comparisons. The general FDR sentence and Table 1's “all comparisons” do not distinguish these families.

**Evidence:** [Stats2_Minor.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Stats2_Minor.m:464), especially lines 473–489; [Figure5_TopographyVariants.m](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Figure5_TopographyVariants.m:350), especially lines 362–370.

**Possible addition:** “BH-FDR correction was applied separately within each spectral metric across all band-by-stage comparisons, and separately within each peak measure across all topography-category pairwise comparisons.”

## Further mismatches uncovered during this pass

These are corrections rather than omissions, so the detailed entries are in the separate mistake report:

- **M11:** transition gap interpolation uses a two-minute bounding-sample span, although Methods says missing intervals of at most one minute.
- **M12:** the normalized within-REM trajectory is interpolated at ten points, although Methods says averaged into ten bins.
- **M13:** Results says cycle index and REM duration were z-scored, while the active model receives their raw cycle-number/minute values.

## Scope and exclusions

Reviewed active data loading/preprocessing, stage/peak extraction, cycle and transition construction, figure-specific timecourses/topographies, sample selection, matching, mixed-model selection, FDR, reliability, and twins against the latest saved Methods and relevant Results/captions. Two cheaper agents audited bounded parts; retained findings were independently checked against executable statements and, where needed, MATLAB documentation.

Already described choices were not relisted: whole-recording clean-REM inclusion, most artefact thresholds, PSD/specparam settings, harmonic exclusion, custom-band limits, the basic transition windows/normalization, manual blinding, the principal ICC/SEM/Falconer procedures, Fisher-z averaging and permutation counts, and the Figure 4H cycle thresholds. Fine implementation details such as seeds, file handling, frequency-bin rounding, and optimizer tolerances were excluded.

This was a source audit. Raw EEG, caches, and original full numerical outputs were unavailable, and analyses were not rerun. Code changes or additions to Methods should be based on the revision that generated the reported results.
