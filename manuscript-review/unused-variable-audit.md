# Unused-variable cleanup

Completed 4 November 2026. This replaces the initial audit with the cleanup record.

## Changes

- Removed unused settings, temporary tables, masks, loaded arrays, and plotting return values from the main figure, methods, and results scripts.
- Removed unused session outputs and stopped computing session matches in scripts that do not use them.
- Removed unused settings and overwritten values from the twin and preprocessing pipelines.
- Removed unused EEG copies, effect-detection outputs, correlation outputs, and temporary allocations in project functions.
- Removed the empty, unreferenced `functions/general/match_epochs.m` stub.
- Removed the unused `plot_periodicpeaks` argument, updated both callers, and removed the unused `SLims` calculations.
- Preserved plotting calls even where their return values were unused.
- Preserved binary-header reads in `readEGI` and channels-file reads in the NIN import functions while discarding their unused results.
- Fixed the missing continuation marker in `interp_128`; its coordinate normalization is used by the interpolation call and was retained.

## Statistical behavior

The paired beta/iota transition test in `Results3_REMSpecificity.m` still includes all finite midpoint pairs. Removed the immediately overwritten amplitude-filtered mask and its unused upstream mask. No amplitude restriction was added to the test.

Saved paper text, fitted models, result arrays, and parameters remain outputs of the results scripts.

## Audit correction

Kept `Parts` in the Figure 1 supplementary example loop: it is used to identify the recording. The unused variable in that block was the axes handle `Ax`, which was removed instead.

## Validation

Checked modified MATLAB files with MATLAB R2025b's standalone Code Analyzer and reviewed the source diff. Full data-dependent figures and analyses were not executed. External/vendor toolbox internals and scratch/extra-check scripts were outside the cleanup scope.
