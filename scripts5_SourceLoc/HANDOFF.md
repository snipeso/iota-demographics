# Agent handoff — 2026-10-10

## Scope and status

User requested planning only, persistent coding instructions, dependencies, methodological questions, and easier tasks delegated to agents. Root `AGENTS.md`, this note, README, and PLAN are the only intended new files. No MATLAB functions/scripts, source model, dependency download, or analysis outputs created. User specifies `scripts5_SourceLoc` despite an existing empty `scripts6_SourceLoc`; preserve both existing folders and use the requested folder. Helper functions go in `functions/gpt`; parameter functions go alongside their analysis scripts.

The shared discussion was successfully read in the in-app browser after web fetch failed. Its final recommendation: MATLAB, original template framework if obtainable, broadband LCMV, source PSD before AAL averaging, existing FOOOF. Treat the previous chat as a proposal, not verified paper evidence. Papers checked: Stern publisher methods, Manyukhina author-hosted full paper, FieldTrip LCMV/workshop documentation, Snipes public repository. Exact Snipes FEM settings still need direct reconfirmation; public source code is absent. Stern code repository/revision/license still needs discovery.

## Repository facts

- `scripts4_Analysis/analysisParameters.m`: `Paths.Cache = Z:\Fortuna\NIN_Processed\Cache\Demographics_Power`; use `AllStagePeaksByBand.mat`, variable `Metadata`, rather than bare `Metadata.mat` or `AllMetadata.csv` without peak columns.
- Selection fields: `Lab`, `Age`, `R_PeakAmplitude_Iota`, `Dataset`, `Participant`, `Session`, `Exists`, `RecordingIndex`. Preserve recording index; add separate rank. Do not call `adjust_metadata` automatically: it changes grouping/deduplication and eligibility.
- Reuse `filepath_from_metadata`; preserves `ParticipantOriginal`/`SessionOriginal` where present. Filenames are participant + dataset + session under dataset directory.
- KISPI `Paths.UncleanEEG` is normally `D:\Data\KISPISleep\Preprocessed\Specparam\MAT`; scripts4's NIN root is not that root. Artifact files are separately available in configured `Final/Artefacts/<Dataset>` as `AllArtefacts`, `ArtefactLabels`, `Time`. MAT EEG input typically includes `EEG`, `Scoring` and sometimes other fields; verify actual headers.
- REM scoring `1`; KISPI scoring epoch 20 s. Loader requested 129 EGI channels, low-pass 50 Hz, resample 200 Hz; do not assume all saved files used that loader revision.
- Common bands Theta 4–8, Alpha 8–12, Sigma 12–16, Beta 16–25, Iota 25–40. Do not use artiParameters' different Iota range. Custom bands from `oscip.utils.bandtable2struct` use peak ± half bandwidth. Existing custom helper has N2-sigma fallback; omit it for REM-only work unless user asks.
- `oscip.compute_power_on_epochs`: source/channel × epoch × frequency. Appears to drop final complete epoch at an exact duration multiple; validate counts or call underlying compute_power per explicit epoch instead. Do not change the sibling repo without authorization.
- `oscip.compute.periodic_stage_power` averages linear power before smoothing/fitting. `oscip.fit_fooof_matlab`, multidimensional fitting, and `oscip.specparam` provide user's MATLAB implementation. Fit 2–45 Hz, median smooth 3, mean smooth 2, width limits [.5 20].
- `oscip.detect.peaks_by_band_by_stage` requires corroboration on at least four other channels. Use `oscip.detect.peaks` and independent band selection for each parcel. Table helpers encode numeric PeakChannel; do not substitute parcel strings into that position.
- New table should retain scripts4 field naming, including `PeakProminance` spelling; distinguish detected spectral peak FWHM from Gaussian fit bandwidth. Source metrics do not inherit scalp units.

## Useful cleaning functions and defects to avoid

Available: `sprep.eeg.line_filter`, `sprep.highpass_eeg`, `sprep.eeglab_ica`, `sprep.eeg.remove_ica_artefacts`, `sprep.interpolate_artefacts`; repository `select_eeg_channels`, `average_reference`, `add_cz`, `remove_bad_epochs_and_channels`; inspect before reuse. No implemented forward/inverse pipeline found in sibling repositories.

Scripts3's end-to-end outputs are not trusted. It selects high-iota REM epochs; calls stale nonexistent `sprep.line_filter`; external-model channel exclusions 17/48/119 are unexplained. `sprep.eeg.clean_whole_night_ica` appears to calculate start samples incorrectly and swallows ICA failures. `cut_out_artefacts` deletes samples without retaining boundary/provenance. Step2 removes boundary events before epoching and a filename helper keeps only the first underscore token. ICLabel-based removal currently takes the maximum class without confidence threshold/audit. Heavy per-epoch interpolation requires care. The ICA-training copy is high-passed; its weights are transferred to broadband data, contrary to part of scripts3 README.

## Continuation

Read PLAN and answers in this chat before implementing. User answered: Stern is primary method reference; Snipes is context for familiar approaches; choose 10 distinct participants (strongest eligible recording each); use existing scalp REM custom bands across parcels. Original model/code availability remains unanswered. Other unresolved geometry/path/review questions are in PLAN. Do not treat pending questions or elapsed time as approval. Inspect actual Windows data/model availability before writing a complete inverse recipe. Record subsequent decisions and checkpoint status here. Match legible PascalCase variables, `RecordingIdx` loops, section separators, explicit parameters, and per-recording saves. Keep source artifacts separate from scripts4 caches.

## Latest user steering

Selection merged into Prep1; downstream stages discover available branch files. Use scripts2 artifact masks, no default redetection. User prefers their scripts3 ICA method: filter before cuts, high-pass training copy, transfer ICA to broadband data; fix only incompatibilities/bookkeeping. RunICA switch and separate ICA/NoICA names/paths requested. Parameter function now exists at scripts5_SourceLoc/sourcelocParameters.m; not executed (toolboxes/data not available here). No analysis scripts implemented yet.

Primary parcel/map outcome is custom-band **average periodic power**, not peak amplitude; no parcel peak-selection requirement. Earlier PLAN/table peak requirements are superseded. Existing oscip power_bands computes frequency-bin mean. Pending: montage/model assets, retained bout/cap/interpolation limits, group mean/median. Recommend FieldTrip template three-layer EEG BEM + actual EGI montage alignment, with Stern LCMV; verified official documentation links in PLAN. Update README/model paths after assets are settled.

## Implementation completed as a draft, 2026-10-10

User authorized implementation. Created Prep1_CleanREMSleep, Prep2_SourceReconstruction, Analysis1_SourcePower, Analysis2_SourceOscip, Figure9_SourceMaps; all helpers under functions/gpt. Last steering: EGI Geodesic128 chanlocs available, no Elena assets, exclude Cz entirely; minimum20 clean REM minutes, last up to30 retained, group arithmetic mean. Earlier10-minute/5-minute-bout/manual-review/missing-inflated proposals are superseded.

Prep1 assesses amplitude-ranked recordings until ten distinct participants saved; Eligibility.mat logs minutes/status and Selection.mat holds top-level SelectedMetadata/SelectionID/Parameters. All saved branch files carry SelectionID. sourceLocFiles ignores stale cohort files. A Prep1 rerun creates a new cohort ID and reuses cleaning when input stamps/epochs/cleaning settings match; downstream checkpoints consequently recompute for the new ID. Without rerunning Prep1, Refresh controls reuse. Scripts are bootstrapped from their own location.

Source geometry uses default FieldTrip standard_bem, cortex5124/AAL, numerical-rank kappa,10% lambda,fixed orientation. Filters are saved, then applied epochwise in Analysis1 instead of saving large source time series. Alignment is first-time interactive, requires Source.ElectrodeUnit, and preserves full EEG montage before bad-channel dropping so alignments can serve different retained subsets. Changing geometry needs new alignment/Refresh. SPM12 mesh inflation is required unless matching inflated mesh is supplied. Source.Method/FixedOrientation fields describe the implemented fixed LCMV method, not supported arbitrary method switches.

No MATLAB/Octave found, no Windows input data accessible: no runtime or physiological validation performed. Static signatures/schema/checkpoint logic checked; actual ICA, FieldTrip leadfield/filter, inflation, fits and rendering must be checked on Windows. README has setup/run order and precise limits. Remaining science: simulation/leakage and regularization/geometry sensitivity checks proposed but not implemented in the five-script pilot. Source values are oscip log10 residual periodic-spectrum averages, not absolute cortical current power.

Final review fixes: waveform padding now clamps to finite neighboring data, retained output finite checks occur in Prep1, full montage alignment retained across bad-channel subsets, current cohort enforced in Figure9, upstream stamp/settings checks added to Welch/FOOOF caches, and explicit array reshapes added. MATLAB runtime remains unverified. Static file-placement/entry-point/function-name checks passed for five scripts/eight functions; no local functions, varargin/varargout or Cz restoration. Original SPM inflation invocation is an external dependency, not copied source.

User corrected parameter-file placement: sourcelocParameters.m now lives in scripts5_SourceLoc alongside the analysis scripts. Root-path calculation was updated for the new location. Parameter functions are the explicit exception to the helper-function folder rule.

User corrected path setup: removed all script bootstrap/addpath blocks. sourcelocParameters now exactly follows analysisParameters/twinParameters Path + extractBefore + conditional addpath convention. commonParameters adds the functions tree. Earlier bootstrap notes are superseded.

User corrected Refresh scope: removed Parameters.Refresh. Each of the five scripts has its own Refresh variable; preparation/analysis false by default, Figure9 true. Figure9 false reuses complete figure/table outputs when newer than current MapData.
