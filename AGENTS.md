# Instructions for coding agents

## Source localization and code hygiene

- Put new MATLAB helper functions in `functions/gpt`. Parameter functions are the exception: put them alongside the analysis scripts, following the existing repository structure. Put every new analysis, preparation, figure, runner script, and `sourcelocParameters.m` in `scripts5_SourceLoc`. Do not put local functions inside scripts. Do not use the existing `scripts6_SourceLoc` or `scripts5_Twins` for this work.
- Match the surrounding MATLAB code closely: inspect comparable scripts before editing; use its section separators, `%%% Parameters` / `%%% Run` organization, structures, capitalization, naming logic, loops, comments, and save conventions.
- Keep Metadata and Cache as parallel folders, following existing parameter files. Paths.Metadata identifies the original metadata file; cached analysis tables are loaded by filename from Paths.Cache. Do not use Paths.Metadata to identify a file under Cache.
- Above all prioritize human-legible code. Use descriptive variable and function names; avoid shortcuts, cryptic abbreviations, dense expressions, unnecessary abstractions, and stylistic rewrites of unrelated code.
- Follow the main scripts' direct named-variable load/save style. Do not wrap ordinary analysis outputs in a new result struct or add assert statements.
- Use oscip.list_filenames for recording discovery and oscip.compute_power_on_epochs for channel-by-epoch spectra, as in the existing preprocessing scripts. Inspect these implementations before using them.
- Analysis1 projects the full source data and calls oscip.compute_power_on_epochs once per recording. Do not add channel/source block loops.
- Avoid generic result containers such as `Info`. Follow comparable existing functions: return explicitly named results, keep eligibility checks in the script, and put recording metrics in Metadata.
- Avoid `try/catch`. Use explicit checks for expected conditions such as insufficient REM; let unexpected errors stop execution with their original MATLAB traceback instead of catching them and continuing.
- Reuse existing functions from this repository, `../sleep-prep`, and `../eeg-oscillations` wherever suitable. Inspect implementations and verify assumptions rather than inventing duplicate helpers or trusting unfinished end-to-end scripts.
- Prefer EEGLAB for preparation and cleaning. Use FieldTrip where the requested distributed source method has no suitable EEGLAB equivalent. Use the user's `oscip` MATLAB FOOOF implementation and spectral conventions after reconstruction.
- Target MATLAB on Windows, although development/inspection is on macOS. Centralize configurable data/toolbox/model paths; use `fullfile`, not separator-dependent string parsing. Never assume local Windows data drives are mounted on the Mac.
- Keep explicit function inputs and outputs; do not use `varargin` / `varargout`. Use an `arguments` block for defaults where compatible with the project's MATLAB version. Prefer structures for related settings.
- The user's source-localization request authorizes the necessary functions within `functions/gpt`; avoid unnecessary helpers. Earlier `codex.txt` asks permission before creating other functions, which still applies outside that authorized scope.
- Document all dependencies, original reference-code locations, licenses/versions, template assets, and required downloads in `scripts5_SourceLoc/README.md`. Reuse original reference code where available, with attribution and documented adaptations; do not claim to have obtained unavailable code.
- Source-localization pilot: REM only; select KISPI recordings aged 18–30 inclusive with `R_PeakAmplitude_Iota > 0.3`, then the strongest eligible recording from each of the top 10 distinct participants by that amplitude. Stern et al. (2026) is the primary methods reference; Snipes et al. (2022) provides continuity/context. Use existing scalp REM custom bands across parcels. Read scripts4's peak-enriched metadata. Do not run on the full dataset.
- Read EEG from configurable `Paths.UncleanEEG`. Do not rely on scripts3 ICA outputs. Preserve recording/session identity, original epoch/sample provenance, boundaries, artifact masks, and intermediate checkpoints.
- Save computational blocks per recording, then assemble tables/maps. Keep source products separate from existing scalp products; retain custom-band definitions and state missing-data rules explicitly.
- Keep methodological assumptions, unresolved questions, verified references, and implementation status in `scripts5_SourceLoc/PLAN.md` and `HANDOFF.md`, so a different agent can continue.
- The user explicitly requested other agents for easier tasks in this source-localization project; delegate bounded repository/reference checks as useful, keeping methodological decisions and integration with the primary agent.

## Current scope

As of 2026-10-10, the user authorized implementation after the planning discussion. MATLAB/data execution remains unavailable on this Mac. Read the source-localization notes before continuing; distinguish proposals from confirmed decisions.

## Confirmed source-localization refinements

- Participant selection belongs at the start of Prep1. Later scripts simply loop over available per-recording files in the selected ICA/NoICA branch. Do not create a separate selection/eligibility cache, cohort ID, or file-discovery wrapper.
- Use existing scripts2 artifact detections as in scripts4. Follow scripts3 ICA preparation logic; preserve correct boundaries/sample provenance and source-compatible rank/reference handling.
- Load EEG, scoring and artifact variables explicitly in the preparation script, following the existing scripts' direct `load(File, 'Variable', ...)` style. Pass loaded variables into selection/cleaning helpers rather than hiding artifact-file loading inside them.
- `scripts5_SourceLoc/sourcelocParameters.m` defines `Parameters.RunICA`; keep ICA/NoICA outputs in separate branches and use distinct filename labels when scripts are implemented.
- Primary output/brain maps/top-ten rankings are average periodic-spectrum power within the existing scalp REM custom bands. Do not require new parcel peak detection or reproduce channel-style peak selection.

- Exclude Cz permanently: its coordinates are not properly mapped. Never add/reconstruct Cz for this pipeline.
- Require at least 20 minutes of quality-eligible REM per selected recording; retain only the last up to 30 minutes of eligible REM, chronologically. No five-minute bout requirement or amplitude-based epoch selection. Track assessed eligibility and selection failures.
- Use arithmetic means across participants. No Elena assets available. EEG.chanlocs comes from EGI Geodesic 128-channel nets; verify actual coordinate units/alignment rather than silently treating EEGLAB plotting coordinates as MNI.

- Match existing MATLAB path setup: scripts call their parameter function directly without addpath/bootstrap blocks. The parameter function uses the existing Path/extractBefore pattern to locate commonParameters; commonParameters adds the functions tree. Do not introduce separate ProjectDir or gpt-specific path setup.

- Refresh is local to each script, following existing code. Do not put Refresh in shared parameters.
- Put user-adjustable settings and behavior switches at the top of scripts or in their parameter function. Follow the existing direct Refresh/file-exists checks; do not introduce internal reuse flags, fingerprints, or cache-management machinery. Assign data-derived results in their computational blocks.
- Keep template/alignment paths and map appearance settings in sourcelocParameters; helpers must not silently set parameter defaults. Use direct named-variable loads in analysis scripts as well as preparation scripts. Retain structures only when they group related scientific results or toolbox-required inputs.
