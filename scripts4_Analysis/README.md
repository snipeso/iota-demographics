# scripts4_Analysis

<!-- What this stage does: main analyses and figures for the paper -->

## Inputs

<!-- Output of scripts3_PreprocessingICA -->

## Outputs

<!-- Figures, stats tables, saved variables -->

## How to run

Run `RunAll.m`. Scripts execute in this order:

1. `Analysis1_DetectAllStagePeaks.m` — <!-- what it does -->
2. `Analysis2_DetectStagePeaksByBand.m` — <!-- what it does -->
3. `Analysis3_PowerByCycles.m` — <!-- what it does -->
4. `Analysis4_Topographies.m` — <!-- what it does -->
5. `Analysis5_Transitions.m` — <!-- what it does -->

Figures and stats can be rerun independently once analysis outputs are saved:

- `Figure1_TheProblem.m` — <!-- what it shows -->
- `Figure2_TheSolution.m` — <!-- what it shows -->
- `Figure3_SleepStageSpecificity.m` — <!-- what it shows -->
- `Figure4_BandSpecificity.m` — <!-- what it shows -->
- `Figure5_AgeEffects.m` — <!-- what it shows -->
- `Figure6_BandwidthEffects.m` — <!-- what it shows -->
- `Stats1.m` — <!-- what it tests -->
- `Stats1_CycleFactors_MixedEffects.m` — <!-- what it tests -->

## Parameters

Shared parameters are in `analysisParameters.m` (folder-level) and `commonParameters.m` (project-level).

## Notes

<!-- Any caveats, known issues -->
