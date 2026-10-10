# Proposed REM source-localization analysis

Planning date: 2026-10-10. Implementation authorized and scripts drafted after user clarification. No data processing or MATLAB execution has been possible here. The latest implementation notes below supersede earlier proposed defaults.

Windows path check (2026-10-10): actual network folders confirm KISPI EEG/scoring and scripts2 masks under `Z:\HBN - E\KISPISleep`, and combined peak metadata under `Z:\Fortuna\NIN_Processed\Cache\Demographics_Power\AllStagePeaksByBand.mat` (absent from HBN's corresponding cache). All 510 KISPI EEG MAT filenames have matching HBN artifact filenames. Keep these separate roots and write new source products under HBN `Processed\SourceLoc`. This supersedes earlier statements that Windows paths were unverified; MAT contents, recording eligibility, and MATLAB execution remain unverified.

## Scientific aim and recommendation

Locate broad cortical regions with prominent REM periodic spectral peaks, especially iota, in ten distinct adult KISPI participants selected for strong scalp iota, using each participant's strongest eligible recording. Reconstruct broadband source activity using a template EEG model and one LCMV filter per recording, calculate power at each source, aggregate linear spectra into anatomical parcels, average over clean REM epochs, then apply the existing MATLAB `oscip` FOOOF workflow to each parcel and summarize periodic spectra in the scalp-defined custom bands. Preserve full spectra throughout; custom bands constrain band summaries and peak selection, not the broadband inverse or FOOOF input.

This implements the final recommendation of the [shared discussion](https://chatgpt.com/share/6aca4f01-3538-83ed-be0c-bba6b19afde9), with EEGLAB preparation and the project's spectral code. It estimates spectral prominence in a selected pilot; it cannot establish exact generators, population prevalence, or cortical current strength from template EEG alone.

## What the references actually support

- [Stern et al. (2026)](https://onlinelibrary.wiley.com/doi/full/10.1111/psyp.70345): ICA plus segment rejection preceded empirical MEG analysis. Source time series used LCMV with 10% regularization. Its complete sBOSC method adds aperiodic normalization, spatial maxima, and burst-duration rules. We propose reusing the inverse logic, not claiming to reproduce its burst analysis or EEG validation. Its simulations tested 5, 10, and 20 Hz; they do not directly validate this 25–40 Hz template-EEG application.
- [Manyukhina et al. (2022)](https://megmoscow.ru/wp-content/uploads/pubs/10.1186_s13229-022-00498-2.pdf): periodic alpha/beta analysis used sLORETA, source PSDs averaged within labels, and FOOOF. Data were MEG with individual anatomy and empty-room noise covariance; preprocessing used SSP rather than ICA. This supports PSD-before-parcellation, but is not an interchangeable EEG recipe. sLORETA's theoretical localization properties do not guarantee accuracy under template error, multiple sources, and noise.
- [Snipes et al. (2022)](https://doi.org/10.1523/JNEUROSCI.1063-22.2022): the earlier discussion identifies DICS, AAL, and a template FEM/grid as the previous framework. Reconfirm exact forward-model settings against the full methods and original assets before implementation. [Public code](https://github.com/snipeso/Theta-SD-vs-WM) explicitly excludes source-localization scripts.
- [FieldTrip PracticalMEEG tutorial](https://www.fieldtriptoolbox.org/workshop/practicalmeeg2025/handson_sourceanalysis/) supports covariance/filter and rank-aware reconstruction. It is a MEG tutorial; its sensor whitening and single-shell forward model do not transfer directly to this EEG application. [FieldTrip's LCMV notes](https://www.fieldtriptoolbox.org/tutorial/source/beamformer_lcmv/) explicitly require consistent average referencing over the final EEG channel set; this page is marked a draft, so verify implementation options against function documentation/source too.

## Confirmed computational blocks (updated after user clarification)

| File | Work and intermediate products |
| --- | --- |
| `scripts5_SourceLoc/sourcelocParameters.m` | Created parameter function. Common spectral settings; configurable Windows paths; `RunICA` true/false; separate ICA/NoICA output branches. No folders created on inspection. Geometry asset paths remain unset pending confirmation. |
| `Prep1_CleanREMSleep.m` | Select strongest eligible recording per participant, top 10 distinct participants, directly here. Keep selection in memory; save recording metadata with the cleaned EEG. Load original EEG and the existing scripts2 artifact masks, using their label/time/channel handling as in scripts4; do not redetect artifacts by default. Follow scripts3's filtering-before-cutting, matched broadband/2-Hz-high-pass copies, interpolation/reference and ICA transfer logic. Optional ICA removes Eye/Heart/Muscle components; NoICA keeps otherwise equivalent preparation. Save original epoch/sample provenance and boundary information. |
| `Prep2_SourceReconstruction.m` | Loop over available successfully saved CleanREM files in the selected branch. Build matching EEG BEM/leadfield and broadband covariance; check channel order, average reference and numerical rank; make and apply LCMV filters. Save reconstruction and geometry per recording. |
| `Analysis1_SourcePower.m` | Loop over available reconstruction files. Compute source × REM epoch × frequency linear Welch spectra with existing oscip code, 4-s windows/50% overlap, without windows crossing discontinuities. Save per recording/chunk. |
| `Analysis2_SourceOscip.m` | Loop over available source-power files. Average source PSDs within cortical parcels, average valid REM epochs, and fit the user's broadband MATLAB FOOOF workflow. Obtain periodic spectra and average their bins within the existing scalp REM custom bands using the oscip convention. No channel-style parcel corroboration/selection, no strongest-parcel peak prerequisite. Save all parcel results and assemble tables/map arrays. |
| `Figure9_SourceMaps.m` | One figure per band: normal and inflated multi-view cortex showing average periodic power in the scalp-derived custom interval; tables rank the top ten parcels by this same measure. Group mean versus median remains a question. |

No Prep0 script. Every downstream script discovers available files in its active processing branch and reads their embedded recording metadata/custom bands. Available files must belong to the current cohort/settings; there is no separate cohort file or selection identifier. Do not silently mix ICA and NoICA files.

## Spectral outcome and output schema

Confirmed: plot **average periodic power in each recording's scalp REM custom band**, not parcel spectral peak height. Average refers to the existing `oscip.average.power_bands` mean over frequency bins, not an integral. Fit full broadband linear PSD first; its periodic spectrum follows the user's oscip subtraction convention. Do not call it absolute cortical current power or change its units silently. No new parcel peak detection is needed for the primary outcome. Full fit parameters may be retained as diagnostics; the earlier requested per-parcel detected-peak metadata is superseded as a required primary output.

Inherit common bands and FOOOF settings unchanged. Custom bands are the existing scalp REM peak ± half bandwidth, with no N2 fallback. Missing scalp REM bands remain missing. Save one row per recording/parcel with original metadata, ParcelIndex/Parcel/Hemisphere, clean REM duration, source coverage, fit quality, processing branch, custom-band limits, and `R_CustomPeriodicPower_<Band>`. Preserve scalp peak frequency/amplitude/bandwidth as explicitly scalp-derived fields, not parcel-estimated quantities. Map arrays are recording × parcel × band, with geometry/atlas/display correspondence and validity masks. A valid parcel without a local peak still contributes its custom-band periodic-spectrum average; it is not forced to zero or excluded for lacking a peak.

## Recommended deviations and methodological doubts

1. Calculate source power before parcellation. Averaging signed source time series can cancel differently oriented/phased activity.
2. Do not select high-iota epochs inside already selected high-iota recordings. Use all quality-eligible REM, or a predeclared quality-only cap balanced across REM bouts. Confirmed minimum clean REM is 20 minutes; retain the last up to 30 minutes; report exclusions rather than quietly relaxing it.
3. Handle bad channels with a stable recording-level channel set where possible. Heavy epoch-specific interpolation changes spatial mixing and rank; retain masks and justify any interpolation. ICA/referencing also reduce rank, so channel count is not a valid substitute for numerical rank.
4. Do not apply the scalp channel peak-selection process to parcels. The scalp REM custom interval already identifies the target oscillation; summarize every valid parcel in that interval.
5. Prefer a documented cortical atlas with broad parcels. AAL preserves continuity if original volumetric assets are available; Desikan–Killiany is a reasonable surface-native alternative. Atlas choice must follow the available template/model, not invented merges. Broad parcels reduce apparent precision but do not remove leakage or model error. Subcortical/cerebellar AAL labels should not enter cortical top-10 rankings.
6. Normal and inflated plots require matched template surfaces. A volumetric AAL grid is not automatically a cortical surface estimate: record explicit label/sample mapping and coverage, and display parcel values rather than implying vertex-resolution localization.
7. LCMV is a change from Snipes' DICS. A common broadband inverse avoids changing spatial filters at each frequency and permits the requested PSD pipeline; correlated generators can still be attenuated. Regularization/orientation/covariance band must be validated rather than copied blindly from MEG.
8. Add source-method/geometry validation before interpreting rankings: simulated known sources at representative cortex locations and frequencies including 30 Hz, artifact residual checks, regularization sensitivity, and electrode/template perturbations. A second inverse (sLORETA or another justified distributed estimate) is a valuable later sensitivity analysis, but requires a defensible EEG noise model and additional dependencies. Do not fabricate a REM baseline or use MEG empty-room noise for EEG.
9. Fit each recording/parcel before group summaries. Average each participant’s periodic spectrum within their own scalp custom interval before combining participants; the selected cohort has one recording per participant.
10. Preserve discontinuities throughout filtering, ICA bookkeeping, and spectral windows. Never remove boundaries and let Welch windows span pasted REM segments.

## Implementation and validation sequence

First resolve primary reference, obtain/choose EEG model and montage, and settle atlas/custom bands. Then implement cohort selection and inspect one actual MAT input on Windows. Build Prep1 and review ICA/residual artifact diagnostics on one recording. Validate geometry/rank and reconstruction using a known forward-projected source, then process source PSD/parcel spectra on that recording and compare spectral conventions with scripts4. Verify recording/session filenames, saved epoch counts, missing-fit/peak handling, parcel coverage, and normal/inflated vertex correspondence. Only after those checks run the ten-recording pilot; document MATLAB/toolbox versions, completion counts, exclusions, timing, and storage. Optional validation blocks may later become `Analysis3_ValidateSources.m`; they are not yet a committed scope expansion.

## Questions requiring user input

- Confirmed: Stern 2026 is the primary method reference; Snipes 2022 supplies context/continuity, and Manyukhina is supporting evidence. Availability of Elena's assets remains unanswered.
- Confirmed: ten distinct participants, each represented by the strongest eligible recording.
- Confirmed: existing scalp REM peak ± half bandwidth, shared across parcels; broadband FOOOF input.
- What electrode positions exist: individual digitization, EGI manufacturer montage, or only existing Chanlocs? Which net/model and fiducials? Are individual MRI or head-size measurements available?
- Choose AAL with the original volumetric framework, or a surface atlas if original assets are unavailable. Is there a preferred existing coarse AAL grouping?
- Confirm ICA review policy and whether clean REM must be ≥10 minutes. Should the first recording's component/geometry diagnostics be reviewed before continuing the pilot?
- Confirm the Windows paths for scripts4's peak metadata, KISPI unclean EEG/artifacts, output root, and original model/code. Actual data availability and headers have not been inspected on this Mac.

## EEG adaptation recommendation (2026-10-10)

Use Stern’s LCMV method with an EEG-specific realistic three-layer BEM rather than its MEG single-shell model. FieldTrip provides `standard_bem.mat` in MNI millimeters with brain/skull/scalp compartments and a companion template MRI. Fit the actual EGI electrode coordinates to the template scalp, retain the final average-reference convention and verify alignment visually. A generic 10–20 montage is not a substitute for the EGI montage. This is the practical pilot recommendation, conditional on electrode assets; it is not a claim that BEM universally outperforms FEM. Existing verified FEM assets could be reused if appropriate, but are not required merely because Snipes used them.

Sources: [FieldTrip template EEG head models](https://www.fieldtriptoolbox.org/template/headmodel/), [EEG BEM tutorial](https://www.fieldtriptoolbox.org/tutorial/source/headmodel_eeg_bem/), [template fitting](https://www.fieldtriptoolbox.org/example/fittemplate/). Source location and inflated/normal display meshes must share an explicitly verified coordinate and atlas mapping.

User confirms ICA should follow their own scripts3 method, unless it conflicts with source estimation. Fix bookkeeping defects while preserving that method: filter before cuts, maintain identical retained samples/channels between training and broadband copies, preserve discontinuities, account for rank. ICA is optional, not a prerequisite for the inverse. NoICA retains mask-based cleaning/filtering/reference; labels mean ICA component removal versus no ICA component removal, not clean versus raw EEG.

Still ask: actual EGI coordinates/net model and template assets; scripts3’s 5-minute bout/30-minute cap/10-channel interpolation limits versus all clean REM; group mean versus median. Previously proposed first-participant manual review is a recommendation, not an imposed approval gate. Windows paths remain defaults awaiting verification.

## Implemented decisions

All five requested computational/figure scripts now exist; Prep1 incorporates selection. Top ten distinct participants are chosen by scanning amplitude-ranked eligible recordings, skipping those below 20 clean REM minutes and allowing a lower-ranked recording for a participant if their strongest recording fails. Retain last up to 30 clean minutes across REM bouts; no minimum bout duration or further amplitude selection. Use existing time-domain scripts2 masks (Muscle, Big, Flat, Unplugged), at most ten interpolated channels per epoch, stable exclusion of channels bad in over half of REM epochs, and at least the existing 90-channel minimum. These interpolation/channel thresholds follow the existing preparation logic and remain configurable.

ICA/NoICA branches share selection and preparation rules; ICA retains scripts3 2-Hz training/1-Hz stopband, component-class rejection, and broadband weight transfer. Cz is excluded and never restored. Means are used for source-to-parcel spectra, epoch spectra, frequency-bin periodic summaries, and participant group maps.

FieldTrip bundled BEM/cortical mesh/AAL are defaults; aligned actual chanlocs required. No Elena assets exist. SPM12 original spm_mesh_inflate generates display-only inflated mesh when no matching surface is supplied. Explicit coordinate units are a runtime setup requirement, not another methodological choice. Reference-code copying has not been performed: original inverse routines are FieldTrip calls; original SPM inflation is called as a dependency. The exact Stern release remains unverified, and the complete sBOSC burst pipeline is outside the chosen outcome.

## Latest structure correction

Select participants in Prep1's initial block, then run its cleaning loop on those recordings. No separate selection/eligibility file, cohort identifiers or discovery helper. Subsequent scripts directly list available branch files. Each script has a local Refresh setting and follows existing direct file-exists checks. Internal reuse flags and timestamp/configuration cache machinery have been removed. User-adjustable filtering settings now live in sourcelocParameters; computed results remain within the computational blocks.
