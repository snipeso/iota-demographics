# Parameter usage audit

Reviewed and cleaned up 4 November 2026.

## Subsequent consolidation

Shared resampling/filter settings, clean-channel thresholds, interpolation limits, peak prominence, and peak distance now live only in `commonParameters.m`. Both main and twin preprocessing/analysis inherit the single common `FOOOF` configuration matching the manuscript: R-squared >= 0.95, error <= 0.15, exponent range 0.5–4.5. This preserves the original preprocessing thresholds. Outputs generated months before these edits can be reused; the temporary stricter configuration was reverted. Duplicate scoring-label and plot-preset definitions were removed. `Analysis1_Twins.m` now uses the same `MinStageMinutes = 10` setting as the main analysis, replacing its separate 5-minute `MinStageData` setting. Dataset-specific paths and channel lists remain local. The original findings below describe the pre-consolidation code.

## Cleanup completed

Removed the unused definitions listed below, except `analysisParameters.Paths.Metadata`, which is now used by `Analysis1_AssembleMetadata.m` through `readtable(Paths.Metadata)`. Removed the dependent `Filenames` assignments from both preprocessing parameter functions. Retained shared defaults required by other pipelines: removing an unused twin Welch override or artefact Bands override does not delete the inherited common structure.

The tables below document the findings before cleanup. The other older ICA/configuration issues listed at the end were not changed. MATLAB Code Analyzer reported no diagnostics for the seven edited parameter/metadata scripts; full data-dependent execution was not performed.

## Method and scope

Inspected all eight `*Parameters.m` scripts, including fields constructed in local `Paths`, `Stats`, `Bands`, `Channels`, `Filenames`, and `OriginalSessionLabels` structures. The initial inventory contained 188 static field assignments, including repeated overrides and intermediate structures. Also checked dynamic dataset/channel assignments and inherited settings.

Traced reads through aliases such as `Paths`, `StatsP`, `StatsParameters`, `ParametersFOOOF`, and `Channels`, and through the relevant local helpers. Checked the sibling oscip, sprep, chART, and Matcycle code where settings are passed to helpers. Comments, unrelated variables with the same name, and merely saving the complete `Parameters` struct do not count as applying a setting.

This is a static review of the checked-out code. External scripts outside these repositories may use exported settings. A value used only by an optional or older script is distinguished from a field with no consumer.

## Fields with no operational consumer found

| Defined in | Field | Evidence / interpretation |
| --- | --- | --- |
| `commonParameters.m` | `MinTime` | No active read of this field. Local variables called `MinTime` are instead initialized from `MinChannelData`. |
| `commonParameters.m` | `MinChannels` | No read or forwarding of this field. The stored value of 90 does not configure the analysis. An oscip helper has its own argument named `MinChannels`, which is not supplied from this setting. |
| `commonParameters.m` | `PlotProps.Powerpoint` | No selected Powerpoint branch in the project. The Manuscript branch is used. |
| `commonParameters.m` | `Stats.ANOVA.ES`, `Stats.ANOVA.nBoot`, `Stats.ANOVA.pValue` | No consumer of `Parameters.Stats.ANOVA` or its aliases. Current models use other statistics code. |
| `commonParameters.m` | `Stats.ttest.nBoot` | Current paired/unpaired t-test helpers do not read it; their Cohen's d calculation does not use bootstrapping. |
| `commonParameters.m` | `Stats.Trend` | No consumer of this statistics field. chART uses a different `PlotProps.Stats.Trend`, supplied by the plotting presets. |
| `commonParameters.m` | `Filenames.*.Metadata` and resulting `Filenames` struct | Copied/subset by preprocessing parameter functions but not used by their scripts. Unrelated local `Filenames` lists in figure scripts do not consume this setting. |
| `analysisParameters.m` | `Paths.SourceEEG`, `Paths.Core`, `Paths.MetadataFolder` | No active consumer in the analysis pipeline. |
| `analysisParameters.m` | `Paths.Metadata` | No read of this configured CSV path. See the metadata-loading issue below before treating it as disposable. |
| `artiParameters.m` | `Paths.Core`, `Paths.Metadata`, `Filenames` | No active consumer in the artefact/preprocessing scripts. The commented alternative path expressions do not count. |
| `artiParameters.m` | `MinStageData`, `MinTimeSleepCycles` | No consumer in the scripts initialized with `artiParameters`. Same-named settings from the twin/ICA configurations do have consumers. |
| `artiParameters.m` | `Bands.Delta`, `Theta`, `Alpha`, `Sigma`, `Beta`, `Iota`, `Gamma` | No consumer of the Bands override in this preprocessing pipeline; `calculate_spectral_power` fits spectra and does not read `Parameters.Bands`. Band settings in the separate analysis/twin configurations are used. |
| `twinParameters.m` | `Paths.Core` | All paths are built from local `Core`; the saved `Paths.Core` field is not used. |
| `twinParameters.m` | `MinTimeSleepCycles` | No cycle-cleaning consumer in the twin scripts. |
| `twinParameters.m` | `Welch.WindowLength`, `Welch.Overlap` | Twin preprocessing starts from precomputed `EpochPower`; it never calls the waveform-to-Welch calculation using these values. These fields are used in the separate artefact preprocessing configuration. |
| `ninPrepParameters.m` | `Channels.OuterOuterEdge` | The importer does not read this list or pass the Channels structure onward. |
| `icaPrepParameters.m` | `Paths.Metadata`, `Filenames` | No operational consumer found in the ICA scripts. |

## Settings with confirmed consumers

The following are retained as used; fields grouped under a structure are applied directly, used to build another applied field, or used dynamically.

| Parameter script | Used settings and representative consumers |
| --- | --- |
| `commonParameters.m` | `Datasets` lab lists and `Datasets.All`: metadata assembly and group models. `Labs`: constructs `Datasets.All`. `EpochLengths` and `LineNoise`: dataset-specific preprocessing/analysis. `Labels.ScoringLabels` and `Labels.ScoringIndexes`: stage selection. `Bands`: stage/band calculations. `MinStageMinutes`: analysis inclusion thresholds. `PlotProps.Manuscript`: figures and plotting helpers. `Stats.Alpha`, `Stats.ttest.dep`, `Stats.UnpairedVartype`: FDR and t-tests. `Channels.notEEG`, `EEG`, `outerEdge`, `innerEdge`, `coreEEG`: selection, reference, and plotting. `Paths.Cache`: consumed by the optional ICA scripts; overridden by main analysis/twin configurations. |
| `commonParameters.m` / preprocessing overrides | `Welch.WindowLength` and `Welch.Overlap`: `calculate_spectral_power`. `FOOOF.FrequencyRange`, `MedianSmoothSpan`, `MeanSmoothSpan`, `peak_width_limits`: spectral fitting. `FOOOF.RangeExponents`, `RangeOffsets`, `MinRSquared`, `MaxError`, `ExponentVarianceThreshold`, `zResidualThreshold`: `specparam_artefact_detection`, via the passed FOOOF structure. These fields have consumers even where a child parameter function overrides the common default value. |
| `analysisParameters.m` | `Paths.Processed`, `Results`, `SourcePower`, `Cache`: recording inputs, caches, and output files. `MinPeakProminance`, `MinPeakDistance`: forwarded to oscip peak detection and ultimately `findpeaks`. `HarmonicsRange`: average-stage peak harmonic exclusion. `SplitBandwidthValue`, `AmplitudeThreshold`, `AgeBins`: results/figures. `PlotProps.Manuscript.Figure.Width`: figure layout. |
| `artiParameters.m` | Selected `Datasets`, derived `EpochLength`, `Paths.Preprocessed` (builds `UncleanEEG`), `Paths.UncleanEEG`, `Processed`, `Artefacts`: input/output. `MinChannelData`, `MinGap`, `MaxChannelsToInterpolate`: clean-channel/epoch processing. Welch and FOOOF overrides: `calculate_spectral_power` and artefact detection. |
| `twinParameters.m` | `Paths.Power`, `Scoring`, `Assembled`, `Specparam`, `Metadata`, `Cache`, `Results`: twin import, processing, and reporting. `EpochLength`, `MinStageData`: stage inclusion in `Analysis1_Twins`. `MinChannelData`, `MinGap`, `MaxChannelsToInterpolate`: `Prep2_Oscip`. FOOOF settings: fitting and artefact detection. `ScoringLabels`, `ScoringIndexes`, `Channels.Remove`: `Analysis1_Twins`. `PlotProps.Manuscript`: twin figures. |
| `kispiPrepParameters.m` | All locally added settings have consumers: `Paths.Metadata`, `OriginalScoring`, `RawEEG`, `Artefacts`, `Preprocessed`; `NewSampleRate`, `LowPassFilter`; and the `OriginalSessionLabels` mapping, dynamically indexed by dataset and session folder in `Prep3_AssembleSleepData`. This does not mean every possible mapping entry is exercised by every dataset run. |
| `ninPrepParameters.m` | `Paths.RawEEG`, `Metadata`, `Preprocessed`, `NewSampleRate`, `LowPassFilter`: NIN `Prep1_EEG2MAT`. The added channel-edge list is the exception above. |
| `smartPrepParameters.m` | All locally added settings have consumers in SMART `Prep1_EEG2MAT`: `Paths.RawEEG`, `Metadata`, `Preprocessed`, `Sessions`, `NewSampleRate`, `LowPassFilter`. |
| `icaPrepParameters.m` | Selected `Datasets`; `Paths.Preprocessed` (builds `UncleanEEG`), `UncleanEEG`, `QuickProcessed`, `ICAPreprocessed`, `ICAProcessed`, `Final`; `Channels.SourceLocChannels`; `MinChannelData`, `MinGap`, `MinTimeSleepCycles`, `MaxChannelsToInterpolate`: the optional ICA scripts. `Paths.Final` and `ICAPreprocessed` also drive directory creation in the parameter function. |

## Configuration issues discovered while tracing

1. **Configured metadata CSV is bypassed.** `Analysis1_AssembleMetadata.m` calls `readtable(Path)` after defining `Paths = Parameters.Paths`, rather than reading `Paths.Metadata`. This leaves the configured `analysisParameters.Paths.Metadata` unused and can depend on an undefined/stale workspace variable. It looks like a missing connection, not simply an obsolete setting.
2. **Channel-field case mismatch in an older ICA script.** `Step1_Preprocessing.m` reads `Parameters.Channels.CoreEEG`; the shared configuration defines `coreEEG`. MATLAB field names are case-sensitive.
3. **Other settings expected by that ICA script are missing.** `Step1_Preprocessing.m` reads `Parameters.EpochLength`, but `icaPrepParameters` and its shared parent define only the per-dataset `EpochLengths`. The newer `Preprocess_ICA.m` uses the per-dataset form.
4. **Some `artiParameters` branches lack `Dataset`.** `EpochLength = Parameters.EpochLengths.(Dataset)` is computed after the Lab switch, but the SMART and Bern branches do not assign `Dataset`. Those branches cannot reliably initialize their epoch length.

The cleanup above addresses unused definitions and the metadata-loading connection. The remaining configuration issues are recorded for separate work.
