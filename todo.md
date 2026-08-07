# Manuscript–code audit: text updates

Each numbered item below states the manuscript or analysis action required, followed by the code that prompted it.

## Required actions

1. **Recalculate the paired wake–REM iota comparison and update its reported mean difference and test statistic.**

   The variables used by the paired test are assigned in `scripts4_Analysis/Stats2_Minor.m:111`:

   ```matlab
   WFreq = MetadataUnique.N2_PeakFrequency_Sigma;
   RFreq = MetadataUnique.R_PeakFrequency_Iota;
   ```

   The subsequent paired test uses those reassigned values at `scripts4_Analysis/Stats2_Minor.m:120`:

   ```matlab
   SWR = paired_ttest(RFreq(ValidWR), WFreq(ValidWR), Stats);
   fprintf('Paired t-test, wake vs REM iota: ...')
   ```

   On a top-to-bottom execution, this test compares REM iota with N2 sigma despite its print label. Run the paired test using wake iota and REM iota, then replace the reported mean difference and `t = 3.29` with the recalculated values.

2. **Recalculate the high-frequency REM–wake amplitude result after correcting its validity filter, or remove its numerical result from the text.**

   `scripts4_Analysis/Stats2_Minor.m:157`:

   ```matlab
   UpperRAmp = MetadataUnique.R_PeakAmplitude_Iota( ...
       MetadataUnique.R_PeakFrequency_Iota >= 35 & ...
       ~isnan(MetadataUnique.W_PeriodicPower_Theta));
   ```

   The REM amplitude values are filtered using wake theta periodic-power availability. Verify the reported high-frequency REM–wake amplitude correlation before retaining its numerical value.

3. **Remove the claim that NIN outer-edge channels were removed before interpolation.**

   The parameter file defines the outer-edge channels in `scripts1_Preprocessing/parameters/ninPrepParameters.m:32`:

   ```matlab
   Channels.OuterOuterEdge = ...
   ```

   But the active NIN import removes only labels containing `P` before down-channeling in `scripts1_Preprocessing/Prep1_EEG2MAT.m:75`:

   ```matlab
   EEG = pop_select(EEG, 'nochannel', find(contains({EEG.chanlocs.labels}, 'P')));
   EEG = downchannel_256_to_128(EEG);
   ```

   No active use of `OuterOuterEdge` was found. Remove the edge-channel-removal claim from the Methods.

4. **Rewrite the temporal-artifact Methods so that filtering, zeroing, muscle detection, and average referencing appear in their actual order.**

   The artifact-detection copy is filtered first in `sleep-prep/+sprep/automatically_detect_artefacts.m:10`:

   ```matlab
   EEGFiltered = filter_highpass(EEGDetection, .5);
   EEGFiltered = filter_line(EEGFiltered, LineNoise, true);
   ```

   Only `ArtefactsBig` are zeroed before muscle detection at line 33:

   ```matlab
   EEGFiltered = zero_artefacts(EEGFiltered, ArtefactsBig);
   ```

   Muscle detection then occurs immediately at line 37:

   ```matlab
   ArtefactsMuscle = sprep.detect.muscle_bursts(EEGFiltered, ...)
   ```

   Average referencing occurs later in `sleep-prep/+sprep/light_eeg_preprocessing.m:21`:

   ```matlab
   EEG = set_artefacts_to_nan(EEG, Artefacts);
   EEG = rereference_data(EEG);
   ```

   The Methods should not say that artifact types 1–3 were all zeroed and the signal average-referenced before muscle detection.

5. **Replace “channel median” with “median across all channels and time samples” in the muscle-artifact Methods.**

   `sleep-prep/+sprep/+detect/muscle_bursts.m:20`:

   ```matlab
   Thresholds = MedianMultiplierThresholds .* median(SmoothData.data, 'all');
   ```

   This is the median over all samples and channels. Replace “20×/100× the channel median” with “20×/100× the median across all channels and time samples in the detection data.”

6. **Replace the model-error sentence with: “Model error was quantified as the mean absolute error between the observed and modeled log10 power spectra across frequency bins.”**

   `eeg-oscillations/+oscip/+sputils/init_model_params.m:77`:

   ```matlab
   model_params.error_metric = 'MAE';
   ```

   The input power spectrum is converted to log10 power in `eeg-oscillations/+oscip/specparam.m:58`:

   ```matlab
   model.power_spectrum = log10(power_spectrum(range(1):range(2)));
   ```

   The fitted spectrum is the sum of the periodic and aperiodic model components in `eeg-oscillations/+oscip/+sputils/fit_model.m:50`:

   ```matlab
   model.modeled_spectrum = peak_fit + ap_fit;
   ```

   The residual and error are calculated in `eeg-oscillations/+oscip/+sputils/calc_error.m:29`:

   ```matlab
   residuals = model.power_spectrum - model.modeled_spectrum;
   model.error = mean(abs(residuals));
   ```

   Thus, the code calculates one mean absolute error per model fit by taking the absolute observed-minus-modeled residual at each fitted frequency bin and averaging those absolute residuals. It does not calculate a squared error and does not calculate the error from the flattened spectrum.

7. **Rerun the stage-level specparam and downstream peak analyses after applying the preprocessing peak-width limits.**

   Segment fitting passes the stated 0.5–20 Hz width limits in `functions/eeg/calculate_spectral_power.m:50`:

   ```matlab
   AdditionalParameters.peak_width_limits = [.5 20];
   ```

   The stage-level refits now pass the same configured limits explicitly in `scripts4_Analysis/Analysis2_DetectAveragePeaks.m:76`:

   ```matlab
   oscip.compute.periodic_stage_power(...
       ..., struct('peak_width_limits', Parameters.FOOOF.peak_width_limits));
   ```

   The same argument was added to `scripts4_Analysis/Analysis3_DetectMaxPeaksByBand.m`, `scripts4_Analysis/Figure2_NightConsistency.m`, and `scripts5_Twins/Analysis1_Twins.m`. Rerun these analyses and regenerate their dependent statistics and figures. The manuscript can then describe 0.5–20 Hz peak-width limits for both preprocessing and stage-level fits.

8. **Resolve the exponent–offset argument-order problem, rerun the artifact detection if necessary, and then make the supplement state the direction actually used.**

   The caller supplies offsets first in `eeg-oscillations/+oscip/+detect/specparam_artefact_detection.m:33`:

   ```matlab
   uncorrelated_exponents_from_offsets(Offsets, Exponents, ...)
   ```

   But the function signature expects exponents first in `eeg-oscillations/+oscip/+detect/uncorrelated_exponents_from_offsets.m:1`:

   ```matlab
   function Artefacts = uncorrelated_exponents_from_offsets(Exponents, Offsets, ...)
   ```

   It subsequently predicts its second argument from its first at line 19:

   ```matlab
   Artefacts = linear_outlier_detector(Offsets, Exponents, Threshold);
   ```

   With the caller’s reversed order, the active calculation is effectively offset-from-exponent residuals, whereas the supplement describes exponent-from-offset residuals. This looks more like a code argument-order issue than something that should automatically be rewritten in the paper. Establish the intended regression direction first.

9. **Rewrite the peak-overlap rule using the candidate peak’s own fitted width.**

   `eeg-oscillations/+oscip/+detect/peaks.m:30`:

   ```matlab
   Range = locs(PeakIdx) + [-w(PeakIdx)/4; w(PeakIdx)/4];
   Segment = Spectrum(Frequencies >= Range(1) & Frequencies <= Range(2));
   if any(Segment > pks(PeakIdx))
       Remove(PeakIdx) = true;
   end
   ```

   The check examines whether a higher spectral value occurs within ±¼ of the candidate peak’s own fitted width. Replace the Methods description about overlap with “a candidate was rejected if a higher spectral value occurred within ±¼ of its fitted width.”

10. **Change the cross-channel frequency-agreement threshold in the Methods from 1 Hz to 0.5 Hz.**

    `eeg-oscillations/+oscip/+detect/peaks_by_band_by_stage.m:9`:

    ```matlab
    MinChannels = 4;
    MaxDiffFrequency = .5;
    MaxDiffAmplitude = .5;
    ```

    The enforcement occurs at line 90:

    ```matlab
    SimilarFrequency = abs(ChannelFrequencies - PeakFrequency) <= MaxDiffFrequency;
    SimilarAmplitude = ChannelAmplitudes >= PeakAmplitude * MaxDiffAmplitude;
    ```

    Replace “within 1 Hz” with “within 0.5 Hz.”

11. **Make two edits in Methods → Analysis → REM band transitions: change the resampling resolution to 5 seconds and change the sigmoid-padding count to 120 five-second samples per side.**

    First, replace:

    > “First, the custom band timecourses described above were smoothed with a moving mean of 1 minute, then up-sampled to 10 s epochs, so that all data had the same temporal resolution.”

    with:

    > “First, the custom-band time courses described above were smoothed with a 1-minute moving mean and then linearly upsampled to a common 5-second resolution.”

    The target resolution is set in `scripts4_Analysis/Analysis6_Transitions.m:26`:

    ```matlab
    NewEpochLength = 5;   % seconds
    ```

    and linear interpolation is applied at lines 112–116:

    ```matlab
    UpsampleFactor = EpochLength/NewEpochLength;
    BandPower = upsample_linear(BandPower, UpsampleFactor);
    ```

    Second, replace:

    > “The data was padded before and after the transition by 10 min (60 × 10 s epochs).”

    with:

    > “For sigmoid fitting, the transition time series was padded by 10 minutes on each side (120 five-second samples per side).”

    The transition window contains 120 five-second samples in `scripts4_Analysis/Analysis6_Transitions.m:43`:

    ```matlab
    TransitionTime = (-WindowMinutes*60:NewEpochLength:WindowMinutes*60);
    TransitionTime = (TransitionTime(1:end-1) + NewEpochLength/2)./60;
    ```

    The sigmoid function uses the number of samples in that 10-minute transition window as the number of samples added to each side in `functions/eeg/parameterize_transitions.m:14`:

    ```matlab
    Npad = numel(Time);  % 120 samples
    Data_pad = [repmat(StartValue,Npad,1); Data(:); repmat(EndValue,Npad,1)];
    ```

12. **Rewrite transition artifact rejection as a band-specific exclusion rule.**

    `scripts3_Analysis/Analysis6_Transitions.m:240`:

    ```matlab
    TooManyNans = mean(isnan(Snippet), 2) > 1/3;
    Snippet(TooManyNans, :) = nan;
    ```

    A transition remains if at least one band passes, at line 254:

    ```matlab
    if ~all(TooManyNans)
    ```

    Replace “the entire transition was excluded when more than one third consisted of artifacts” with “individual frequency-band trajectories were excluded when more than one third of that band’s transition window was missing; a transition was retained if at least one band remained valid.”

13. **Remove the claim that REM trajectories were averaged within participant and describe the pooled bout-level observations instead.**

    Each REM bout is appended as its own row in `scripts3_Analysis/Analysis6_Transitions.m:157`:

    ```matlab
    REMQuantiles = [REMQuantiles; BoutQuantiles];
    REMQuantilesMetadata = [REMQuantilesMetadata; BoutMetadata];
    ```

    The participant-averaging section at line 171 applies to transition matrices, not `REMQuantiles`:

    ```matlab
    TransitionPowerParticipant = ...
    ```

    State that bouts were normalized to ten bins and pooled as bout-level observations. Remove the claim that all bouts were first averaged within participant.

14. **Change the Figure 3C caption from within-participant z-scoring to z-scoring across the plotted observations.**

    The plotting code calls `zscore_nans` in `scripts5_Figures/Figure3_BandSpecificity.m:147`:

    ```matlab
    Data = zscore_nans(Data);
    ```

    The helper computes a single mean and standard deviation over the whole supplied array at line 506:

    ```matlab
    DataMean = mean(Data(:), 'omitnan');
    DataSTD = std(Data(:), 'omitnan');
    Data = (Data - DataMean) ./ DataSTD;
    ```

    Change the caption from “z-scored within participant” to “z-scored across the plotted observations.”

15. **Replace “REM bout duration” with “total REM duration within a sleep cycle” throughout the abstract, Results, Figure 3E caption, and discussion.**

    One record is created per REM-containing sleep cycle in `scripts3_Analysis/Analysis4_PowerByCycles.m:121`:

    ```matlab
    for CycleIdx = ...
    ```

    Duration is the total number of REM epochs within that cycle at line 140:

    ```matlab
    REMDur = nnz(REMCycleScores) * EpochLength / 60;
    ```

    Power is averaged across all REM epochs in the cycle at line 150:

    ```matlab
    Power = mean(CyclePower(:, REMCycleScores), 2, 'omitnan');
    ```

    The correlations use the cycle-level rows directly in `scripts4_Analysis/Stats2_Minor.m:348`:

    ```matlab
    corr(AllCycleData.REMDur, AllCycleData.CustomPower, ...)
    ```

    Throughout the Results, Figure 3E caption, abstract, and discussion, replace “REM bout duration” with “total REM duration within a sleep cycle.”

16. **State that peak prevalence used a binomial generalized linear mixed-effects model with a logit link.**

    Continuous outcomes use `fitlme`, but prevalence uses `scripts4_Analysis/Stats3_MixedModels.m:245`:

    ```matlab
    Model = fitglme(Data, Formula, ...
        'Distribution', 'binomial', 'Link', 'logit');
    ```

    Change blanket statements that all demographic effects used linear mixed-effects models. State that continuous peak measures used linear mixed-effects models and peak presence used a binomial generalized linear mixed-effects model with a logit link.

17. **Change the topographic-subtype percentage unit from recordings to participants.**

    The plotting analysis first reduces the metadata to one row per participant in `scripts5_Figures/Figure5_TopographyVariants.m:37`:

    ```matlab
    MetadataUnique = unique_metadata(MetadataManual);
    ```

    Change “approximately 21% of recordings” to “approximately 21% of participants.”

18. **Replace “blinded” with “presented in randomized order.”**

    Display order is randomized in `scripts5_Figures/Figure5_TopographyVariants.m:128`:

    ```matlab
    RandomOrder = randperm(height(MetadataUnique));
    ```

    However, participant or recording information is printed during scoring at line 328:

    ```matlab
    fprintf(...)
    ```

    Replace “blinded” with “presented in randomized order.”

19. **Remove “bootstrapped” from the ICC confidence-interval description and identify the intervals as those returned by ICC(A,1).**

    `scripts5_Figures/Figure2_NightConsistency.m:599`:

    ```matlab
    [R, LB, UB] = ICC(Data, 'A-1', .05);
    ```

    The returned lower and upper bounds are plotted directly. Replace “bootstrapped 95% confidence intervals” with “95% confidence intervals returned by the ICC(A,1) calculation.”

20. **Change the Figure 2 caption to state that KISPI used 20-second spectral epochs and NIN used 30-second epochs.**

    Dataset-specific values are configured in `scripts1_Preprocessing/parameters/commonParameters.m:26`:

    ```matlab
    Parameters.KISPI.SpectralEpochLength = 20;
    Parameters.NIN.SpectralEpochLength = 30;
    ```

    Change “PSDs were calculated from 30-second epochs” to “PSDs were calculated from 20-second epochs in KISPI and 30-second epochs in NIN.”

21. **Remove the Figure 2 caption statement about ±2-Hz dotted guide lines.**

    The plotting helper draws additional lines only when `SamePeakRange` is supplied in `scripts5_Figures/Figure2_NightConsistency.m:529`:

    ```matlab
    if ~isempty(SamePeakRange)
        ...
    end
    ```

    The relevant calls pass an empty value at line 125:

    ```matlab
    plot_night_consistency(..., [])
    ```

    Remove the caption statement that dotted lines indicate ±2 Hz.

22. **Resolve how the twin triplet contributes to the analysis, then make the Methods and Results report the same number of monozygotic pairs.**

    The active analysis uses every twin row in `scripts3_Analysis/Analysis1_Twins.m:32`:

    ```matlab
    for TwinIdx = 1:height(TwinFileList)
    ```

    The figure treats row 25 as a third sibling associated with row 24 in `scripts5_Figures/Figure6_Twins.m:152`:

    ```matlab
    % plot triplet ...
    ```

    An older analysis explicitly excluded pair 25 in `OLD/twins/Analsis1_Flacon.m:36`:

    ```matlab
    TwinFileList(25, :) = [];
    ```

    Thus the Methods statement of 18 monozygotic pairs and Results statement of 19 are not simply alternative wordings. Decide whether the triplet contributes one independent pair or two related comparisons, rerun the sample accounting, and then make Methods and Results agree.

23. **Distinguish the custom-band example twin maps from the canonical-band maps used for twin topographic statistics.**

    Both topographies are calculated in `scripts3_Analysis/Analysis1_Twins.m:103` and line 120:

    ```matlab
    StandardTopo = ...
    PerioTopo = ...
    ```

    But the statistical analysis uses the standard topographies in `scripts4_Analysis/Stats_Twins.m:52`:

    ```matlab
    TwinTopographies = StandardTopographies;
    ```

    Clarify that example maps may show participant-specific/custom-band power, whereas the reported twin topographic correlations were calculated from the canonical standard-band maps.

24. **Limit the Fisher-z statement to analyses where it was actually applied and state that the current twin summaries average raw Pearson correlations.**

    Twin correlations are calculated and averaged as raw Pearson `r` values in `scripts4_Analysis/Stats_Twins.m:108`:

    ```matlab
    R = corr(Topo1', Topo2', 'rows', 'complete');
    ```

    The group summaries operate on those raw values at line 71:

    ```matlab
    mean(RMZ, 'omitnan')
    ```

    Qualify the Methods statement: Fisher transformation was used for the night-to-night correlations where applicable, but not for the twin topographic correlations in the current code.

25. **Add the top-ten-channel selection and N2-sigma fallback to the custom-band power Methods.**

    If no REM sigma peak exists, the N2 sigma frequency is substituted in `functions/eeg/average_custom_band_channels.m:14`:

    ```matlab
    if isnan(REMSigmaFrequency)
        REMSigmaFrequency = N2SigmaFrequency;
    end
    ```

    Power is then averaged over the selected top channels at line 25:

    ```matlab
    Power = mean(Power(Top10Channels, FrequencyIndices), 'all', 'omitnan');
    ```

    The top ten channels are selected from the REM peak topography in `scripts3_Analysis/Analysis3_DetectMaxPeaksByBand.m:142`:

    ```matlab
    [~, Top10Channels] = maxk(..., 10);
    ```

    Add these details to the custom-power Methods. The current description of only integrating peak frequency ± half-bandwidth is incomplete.

26. **Add short-gap closure and spatial-hole adjustment to the final artifact-cleanup Methods.**

    `sleep-prep/+sprep/remove_bad_epochs_and_channels.m:22`:

    ```matlab
    Artefacts = close_small_gaps(Artefacts, ...)
    ```

    Line 29:

    ```matlab
    Artefacts = adjust_spatial_holes(Artefacts, ...)
    ```

    Add that short valid gaps between artifacts were closed and isolated spatial holes were adjusted.

27. **Add the transition smoothing, limited gap filling, RMSE threshold, and sigmoid plausibility checks to the Methods.**

    Smoothing restores missing regions and only fills limited gaps in `scripts3_Analysis/Analysis6_Transitions.m:324`:

    ```matlab
    SmoothedData = movmean(...)
    SmoothedData = fillmissing(..., 'linear', ..., 'MaxGap', SmoothEpochs);
    ```

    Fits with excessive error are rejected in `functions/eeg/parameterize_transitions.m:68`:

    ```matlab
    if RMSE > RMSEThreshold
    ```

    Additional endpoint, midpoint, and direction constraints are applied at line 76:

    ```matlab
    if ...
    ```

    Add the one-minute moving average, limited linear gap filling, RMSE threshold of 1, and direction/range plausibility checks to the Methods.

28. **Add the sleep-cycle definition, cycle-1 exclusion, AIC model selection, and Figure 4H slope inclusion criteria to the Methods.**

    Cycles are built after recoding early stages and locating sustained NREM/wake periods in `sleep-prep/+sprep/+detect/detect_sleep_cycles.m:9`:

    ```matlab
    % force first N2 ...
    % assign N1/wake ...
    ```

    Candidate cycle models are selected by AIC in `functions/statistics/select_lme_interactions.m:36`:

    ```matlab
    AIC = ...
    ```

    The first cycle is excluded in `scripts4_Analysis/Stats3_MixedModels.m:94`:

    ```matlab
    Data(Data.CycleIdx == 1, :) = [];
    ```

    Figure 4H slopes require more than 10 minutes of REM in a cycle and at least two qualifying cycles in `scripts3_Analysis/Analysis4_PowerByCycles.m:198`:

    ```matlab
    Valid = Cycles.REMDur > MinMinutes;
    if nnz(Valid) < 2
    ```

    Add the cycle definition, exclusion of cycle 1, model-selection procedure, and slope inclusion criteria.

29. **Regenerate Figure 4 after assigning bandwidths of exactly 6 Hz to the narrow group.**

    Figure 4 now assigns bandwidths at or below the configured 6-Hz boundary to the narrow group in `scripts4_Analysis/Figure4_AgeEffects.m:51`:

    ```matlab
    MetadataUnique.Bandwidth(MetadataUnique.R_PeakBandwidth_Iota <= SplitBandwidthValue) = 1;
    MetadataUnique.Bandwidth(MetadataUnique.R_PeakBandwidth_Iota > SplitBandwidthValue) = 2;
    ```

    The cycle model uses the same classification in `scripts4_Analysis/Stats3_MixedModels.m:103`:

    ```matlab
    IsNarrow = Bandwidth <= 6;
    ```

    Regenerate Figure 4 so its narrow/broad groups reflect the corrected boundary. The manuscript’s “≤6 Hz” definition now matches both analysis paths.

30. **Document and verify the calculation behind the reported age-stratum counts, or remove those exact counts.**

    The relevant descriptive binning uses `scripts4_Analysis/Stats2_Minor.m:315`:

    ```matlab
    BWBins = [0 20 40 80];
    ```

    This does not correspond to the manuscript’s groups such as children under 12, ages 20–30, and over 30. Remove the exact age-stratum counts until their calculation has been documented and verified.

31. **Describe the age-related transition finding as a difference-score association and label the separate iota, beta, and REM-offset statements as descriptive observations.**

    The code tests an overall difference between transition directions in `scripts4_Analysis/Stats2_Minor.m:396`:

    ```matlab
    paired_ttest(...)
    ```

    For age, it tests only the iota-minus-beta timing difference into REM at line 410:

    ```matlab
    TimingDifference = IotaTimingIntoREM - BetaTimingIntoREM;
    corr(Age, TimingDifference, ...)
    ```

    No separate inferential tests were found showing that the age effect is specifically due to iota anticipation and beta delay, or an equivalent age test at REM offset. Rewrite those claims as descriptive observations.

32. **Add the five-minute stage minimum, analysed-channel selection, and off-diagonal construction of the twin “unrelated” distribution to the Methods.**

    The unrelated comparison is constructed from off-diagonal pairings rather than a set of independent unrelated participants in `scripts4_Analysis/Stats_Twins.m:102`:

    ```matlab
    for Twin1 = ...
        for Twin2 = ...
    ```

    Twin stages require at least five minutes in `scripts1_Preprocessing/parameters/twinParameters.m:31`:

    ```matlab
    Parameters.MinStageData = 5;
    ```

    The analysis further selects a reduced channel set in `scripts3_Analysis/Analysis1_Twins.m:76`:

    ```matlab
    EEG = pop_select(EEG, ...)
    ```

    Add the five-minute minimum, analysed-channel selection, and exact construction of the off-diagonal “unrelated” distribution.

33. **State that age effects on visual topographic-class probabilities were tested with binomial logistic regression.**

    `scripts5_Figures/Figure5_TopographyVariants.m:325`:

    ```matlab
    fitglm(..., 'Distribution', 'binomial')
    ```

    State that age-related changes in the probability of each visual topographic class were tested using binomial logistic regression.

34. **Verify the denominator for the one-session peak-loss result and report either the full repeated sample or the peak-positive repeated subset consistently.**

    The code denominator includes only repeated participants with a peak on at least one night in `scripts4_Analysis/Stats2_Minor.m:201`:

    ```matlab
    nPairs = nnz(PeakNight1 | PeakNight2);
    ```

    That is not necessarily all 313 repeated participants. Therefore, the manuscript’s “49/313” is not the proportion calculated by this code block. Confirm whether 313 is intentionally the full repeated sample or whether the denominator should be the peak-positive repeated subset.
