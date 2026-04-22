# [Folder Name]

Brief description of what this stage of the pipeline does and what question it addresses.

## Inputs

- `VariableName` — description, where it comes from (e.g. output of scripts2_PreprocessingBasic)
- `VariableName` — description

## Outputs

- `VariableName` — description, where it is saved
- `VariableName` — description

## How to run

Run `RunAll.m` to execute all scripts in order. Scripts are designed to be run sequentially:

1. `Script1_Name.m` — what it does
2. `Script2_Name.m` — what it does
3. `Script3_Name.m` — what it does

## Parameters

Shared parameters are set in `analysisParameters.m` (folder-level) or `commonParameters.m` (project-level).

## Dependencies

- [sleeptrip](https://github.com/coxroy/sleeptrip) — `st_defaults` must be called first
- [oscip](link) / [sprep](link) / [chART](link) as needed
- MATLAB toolboxes: Signal Processing, Curve Fitting
