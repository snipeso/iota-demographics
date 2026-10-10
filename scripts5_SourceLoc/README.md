# REM source localization

The five scripts and parameter function are implemented as an initial draft. Windows MAT files have been inspected directly, but no ICA, inverse, spectral fit or figure has been executed. MATLAB could not start in the sandbox; the request to run it outside was declined. Review the first recording's results before interpreting the group maps.

## Setup

Load EEGLAB, ICLabel, firfilt, FieldTrip, sleep-prep, eeg-oscillations, chART and cycy using their normal setup procedures. Add full Windows-compatible SPM12 for its original `spm_mesh_inflate` and mesh helper/MEX dependencies, or supply a matched inflated surface. Do not recursively add every FieldTrip/SPM subfolder.

Input folders were checked on the Windows network drive on 2026-10-10. `scripts5_SourceLoc/sourcelocParameters.m` deliberately uses two roots:

- KISPI EEG/scoring: `Z:\HBN - E\KISPISleep\Preprocessed\Specparam\MAT`.
- KISPI scripts2 masks: `Z:\HBN - E\KISPISleep\Final\Artefacts`.
- Combined scripts4 peak metadata: `Z:\Fortuna\NIN_Processed\Cache\Demographics_Power\AllStagePeaksByBand.mat`. This file exists in Fortuna and is absent from the corresponding HBN cache path.
- New source products: `Z:\HBN - E\KISPISleep\Processed\SourceLoc`, with separate ICA/NoICA branches.

All 510 EEG MAT filenames across the ten configured KISPI datasets have matching artifact MAT filenames under HBN. Fortuna's artifact directory contains only NIN datasets; its EEG directory contains only ADHD and EPISL from KISPI, alongside NIN. Use HBN for KISPI recording inputs and Fortuna for the combined analysis metadata. This check verifies folder/file availability, not MAT contents or eligibility of individual recordings. The output folder will be created by the scripts when run.

`Parameters.RunICA` defaults to true; each version has its own output tree and filename suffix. NoICA skips decomposition/component removal but retains epoch/channel selection, filtering and referencing. Neither branch interpolates channels.

Set `Source.ElectrodeUnit` to the actual unit of EEG.chanlocs XYZ (`mm`, `cm`, or `m`). The presence of XYZ alone does not establish physical units. Existing loading code refers to `chans129.loc` and `StandardChanlocs128.mat`; inspect the actual location file/header. Normalized EEGLAB plotting coordinates need explicit scaling/alignment rather than being treated as MNI positions. Missing XYZ must be resolved before modeling. **Cz is excluded permanently**, with no reconstruction/reintroduction.

Prep2 opens FieldTrip's electrode-to-scalp alignment interface on first use when neither a saved alignment nor explicit transform exists. Align orientation, scale, translation and scalp fit. A full EEG montage is retained before recording-specific bad-channel dropping so the alignment can serve different retained subsets. The default alignment file is `Paths.SourceLoc/EGI128_AlignedElectrodes.mat`; changed original coordinates or head model require a new alignment. An explicit `Source.ElectrodeTransform` acts after conversion to millimeters and must map to MNI coordinates.

## Run order

1. `Prep1_CleanREMSleep.m`
2. `Prep2_SourceReconstruction.m`
3. `Analysis1_SourcePower.m`
4. `Analysis2_SourceOscip.m`
5. `Figure9_SourceMaps.m`

Run the same sequence with RunICA switched to preserve both versions. Scripts call sourcelocParameters directly, following the existing workflow. The parameter function locates commonParameters, which adds the functions tree. Prep1 selects participants at its start, then saves only their cleaned recording files. Later stages loop over the files available in the active ICA/NoICA folder. Each script has its own Refresh variable at the top: preparation/analysis default to false, Figure9 to true. Existing outputs are skipped or loaded when Refresh=false; use Refresh=true in the relevant scripts when changing settings or regenerating dependent outputs. There is no separate participant-selection file, cohort ID or automatic cache invalidation.

## Cohort and preparation

Recording selection additionally requires `R_PeakBandwidth_Iota < Parameters.Selection.MaxIotaBandwidth` (default 6 Hz). This strict limit excludes bandwidths equal to 6 Hz and missing/nonfinite values before participant ranking. Existing outputs do not automatically reflect this revised cohort; regenerate the selected recordings in a branch without older out-of-cohort files before assembling downstream results.

Prep1 loads only Metadata from Fortuna's `AllStagePeaksByBand.mat`, filters KISPI, age 18–30 inclusive, scalp `R_PeakAmplitude_Iota > 0.3` and `TimeREM >= 20`, then scans recordings in descending amplitude order. `TimeREM` is total scored REM minutes, added by scripts4 `Analysis1_AssembleMetadata.m` through sleep-prep `standard_hypnogram_parameters`; it is a preliminary eligibility filter, not an artifact-adjusted duration. Each participant is selected once a recording successfully supplies at least **20 minutes** of relatively clean REM. There is one recording loop: existing branch outputs are checked before raw loading, and each needed EEG/artifact file is loaded once. Insufficient recordings are reported and skipped, allowing the next strongest recording for that participant. Unexpected errors stop execution with MATLAB's original traceback; there are no try/catch blocks.

Load saved scripts2 `Artefacts` and `Chanlocs` directly; `Artefacts` is already channels × scoring epochs. Match its rows to retained EEG labels, excluding non-EEG channels and Cz. Reject REM epochs with more than `REM.MaxBadChannelsPerEpoch` (default 10) bad EEG channels, then select the **last up to 30 minutes** chronologically. Only after this cut, exclude any channel bad in **more than `REM.MaxBadEpochProportion` (default 0.25)** of the selected epochs. Exactly 25% does not exclude a channel. Keep at least 90 channels and 20 minutes. There is no second epoch selection after channel removal. Occasional retained-channel artifacts below the threshold are left alone, without interpolation or subsequent segment masks. No sample-level artifact resampling, redetection or gap processing is performed. Original epoch/sample indexes are retained for provenance.

Prep1 keeps two EEG structures for manual quality checking: `REMEEG` contains only the selected epochs/channels, retaining the input reference and without additional filtering or ICA; `ICAEEG` contains the corresponding broadband data after line filtering, average referencing and ICA artifact removal. Both have identical channel and epoch order and are saved. Place a breakpoint on the first line after the ICA call to compare them before saving. No automatic pause or GUI actions are added. With RunICA=false, `ICAEEG` contains the filtered/average-referenced data without component removal.

Both `REMEEG` and `ICAEEG` remain continuous channels × samples matrices with `trials=1`, including during manual comparison and in saved files. The cleaning helper line-filters the single appended REM block, average-references retained channels, and runs one rank-aware ICA decomposition on the 2-Hz high-passed copy (1-Hz stopband). Transfer weights to broadband line-filtered data and remove Eye/Heart/Muscle classes using the existing sprep rule. Save weights, ICLabel probabilities and original rejected indexes. There is no padding or per-run filtering. Concatenation/filtering across joins is the user's explicit simplification. Prep2 splits this 2-D data into FieldTrip trial cells only for covariance, using saved EpochLength and OriginalEpochs. Analysis1 indexes the same scoring-sized blocks directly for PSDs, including the final block. Neither script epochs the EEGLAB structure. Source covariance rank is assessed by Prep2, without another full covariance calculation in Prep1.

Clean-REM duration and channel eligibility are checked in the recording loop. The Recordings table holds assessed results in the workspace, and each saved recording includes its metadata, clean duration, original samples/epoch indexes, removed channel labels, cleaning diagnostics and parameters. No additional eligibility/selection table is saved. The preparation does not rely on scripts3 outputs. Existing files from the earlier interpolation/padded-filtering implementation must be regenerated with `Refresh=true` in Prep1 and the downstream scripts; file-exists checks do not validate old settings.

Direct MAT inspection on 2026-10-10: `P169_BMSAdults_Session1` has 200-Hz EEG with 129 original channels, 1370 scored 20-s epochs and a saved 122 × 1370 artifact matrix. It has 74.7 scored REM minutes and 56.7 REM minutes with at most ten bad channels per epoch. The last 30 minutes require no channel exclusions under the 25% rule. This example verifies the available schema and selection counts, not a source-processing result. EPISL reference `../episl-preprocessing/Processing_v4_ICArt.m` was inspected for cleaning order; no code was copied and interpolation is not used.

## Source method and outcome

Default geometry is FieldTrip's EEG three-layer `template/headmodel/standard_bem.mat`, cortical `template/sourcemodel/cortex_5124.surf.gii`, and AAL `template/atlas/aal/ROI_MNI_V4.nii`. Their paths are defined in sourcelocParameters using the loaded FieldTrip location. Check these bundled assets exist in your release. Alternate normal surfaces and volumetric tissue atlases must use compatible MNI coordinates. An optional inflated mesh must preserve vertex order and indexed faces; otherwise SPM's original inflation generates the matched display mesh. Inflated positions never enter source reconstruction.

Prep2 uses fixed-orientation LCMV, 10% regularization as a starting setting, numerical rank after cleaning/reference, and 2–45-Hz REM covariance. Data/leadfield use identical final channels and average reference. It saves filters, covariance/rank, atlas distances/coverage, aligned electrodes and a geometry PNG. Analysis1 applies filters epochwise and computes source Welch PSD with 4-s windows, 50% overlap, within 20-s scoring epochs. The final complete epoch is included.

Analysis2 averages linear source PSD within cortical parcels and across REM epochs, then applies the user's smoothing and MATLAB FOOOF settings. Custom bands remain scalp REM peak frequency ± half bandwidth, with no N2 fallback. Missing bands remain missing. No new parcel peak is required.

Maps show **mean frequency-bin values of the oscip periodic spectrum within each scalp custom band**, followed by the arithmetic participant mean. The oscip periodic spectrum is log10 power minus its aperiodic fit (pp), not linear excess power, fitted peak height, integrated band power or absolute cortical current strength. This matches the existing custom-band topography convention. Finite fits contribute as in scripts4; error/R² and quality flags are retained for inspection, without silently adding a new quality exclusion.

Map appearance and top-area count are configured in sourcelocParameters through PlotProps and SourceMaps.

Outputs: recording-wise source/parcel checkpoints; AllParcelMetadata and MapData MAT/CSV products; one normal/inflated six-view TIFF/FIG per band; all-area/top-ten CSV tables and group MAT. Primary parcel fields are `R_CustomPeriodicPower_<Band>` and custom interval boundaries. Inherited peak frequency/amplitude/bandwidth remain scalp-derived, not new parcel estimates. Cerebellar/subcortical labels do not enter cortical ranks; unmapped/invalid regions are gray. Tables report valid participant counts.

## Dependencies and original code

| Dependency | Use |
| --- | --- |
| MATLAB, Signal Processing Toolbox | Tables, MAT checkpoints, filters, Welch. Syntax uses arguments blocks/tiled layouts. |
| Optimization Toolbox | Existing oscip MATLAB spectral fitting; confirm requirements of installed revision. |
| EEGLAB, runica, ICLabel, firfilt | EEG handling/interpolation/ICA/filtering; ICLabel needed only for ICA branch. |
| sleep-prep, eeg-oscillations | Existing user cleaning and MATLAB FOOOF functions; load Windows installations. |
| chART, cycy | Existing commonParameters package checks and plotting conventions. |
| FieldTrip | EEG BEM/leadfields/LCMV, geometry/atlas/alignment. |
| SPM12 or provided inflated mesh | Original display-only cortical inflation. |

No dependency was downloaded automatically. Current defaults require neither Python/MNE, FreeSurfer reconstruction, SimBio FEM building nor Parallel Computing Toolbox.

[Stern et al. 2026](https://onlinelibrary.wiley.com/doi/full/10.1111/psyp.70345) is the main inverse-method reference. This pilot uses LCMV logic/regularization but does not implement the full sBOSC burst/spatial-maxima detector or its aperiodic-RMS normalization. The paper identifies [necog-UAM](https://github.com/necog-UAM/) for original code. Exact sBOSC release/license remains unverified; no Stern routines were copied. Paths.ReferenceCode is reserved and currently unused. You do not need sBOSC to run these scripts: original inverse functions are called from FieldTrip, and original mesh inflation from SPM. The adapters here are new code.

[Snipes public repository](https://github.com/snipeso/Theta-SD-vs-WM) explicitly excludes source scripts; Elena's assets are unavailable. [Manyukhina 2022](https://megmoscow.ru/wp-content/uploads/pubs/10.1186_s13229-022-00498-2.pdf) supports source PSD/parcellation precedent. Methods/assets are documented in [FieldTrip EEG BEM](https://www.fieldtriptoolbox.org/tutorial/source/headmodel_eeg_bem/), [head templates](https://www.fieldtriptoolbox.org/template/headmodel/), [cortical meshes](https://www.fieldtriptoolbox.org/template/sourcemodel/), and [SPM original inflation source](https://web.mit.edu/spm_v12/distrib/spm12/spm_mesh_inflate.m). Cite their indicated original publications when reporting results.

Template uncertainty, leakage, correlated-source attenuation and regional sensitivity remain material limitations. Broad parcel maps are exploratory localization of spectral prominence. Known-source simulation and inverse/geometry sensitivity validation remain recommended and have not been performed. See PLAN.md and HANDOFF.md for decisions and implementation history.
