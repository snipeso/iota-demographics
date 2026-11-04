# Twin statistics coverage

Checked against the "Iota in twin children" section and Figure 6 caption in `docs/IotaDemographics_V4.docx` on 4 November 2026.

| Paper output | Producer in Results6_Twins |
| --- | --- |
| Individual iota prevalence | `TwinSummary` and `twin_intro_results_text` |
| Both/one/neither twin has a peak, by zygosity (Figure 6A) | `print_figure_statistics` |
| Pearson correlations for frequency, amplitude, bandwidth by zygosity (Figure 6B) | `print_figure_statistics` |
| MZ-DZ differences between peak correlations | `compare_corr_fisher`, called by `print_figure_statistics`; requires >3 complete pairs and non-perfect correlations |
| ICC(1,1), confidence intervals, pair sample sizes for all three measures | `PeakResults`, `calculate_twin_icc`, `peak_results_text` |
| ACE/AE/CE fits, AICs, selected model, variance components, sample sizes | `fit_twin_ace`, `print_ace`, `ace_results_text` |
| Topography correlations: MZ, DZ, unrelated; means, SDs, sample sizes | `TopographyResults`, `topography_results_text` |
| Topography Welch t, df, p on Fisher-z values | `ttest2(MZZ,DZZ,'Vartype','unequal')` |
| Topography Falconer h2 and c2 | `falconer_fragment` |
| Full statistical specification and copyable methods | `print_analysis_specification`, `twin_methods_text` |

The additional Falconer decompositions of individual peak measures from the old figure statistics block are retained as supplementary descriptive output. The manuscript's primary peak heritability estimates still come from the structural ACE models.

Figure correlations use the original plotted values. ICC/SEM amplitude uses the existing rule that absent peaks are assigned amplitude zero when REM data are available; frequency and bandwidth require peaks in both twins. Consolidation preserves these different data rules rather than changing existing estimates.

## Outputs

- `Results6_Twins_output.txt`: results prose plus figure statistics.
- `Results6_Twins_statistics.txt`: full console appendix, including all model fits and analysis specification.
- `Results6_Twins_methods.txt`: copyable statistical methods.
- `Results6_Twins_results.mat`: primary numerical structures, figure-statistics text, methods/results text, and parameters.

Demographic and sleep-parameter tables remain in `Methods1_Data.m`; plots remain in `Figure6_Twins.m`. `StatsNew.m` was removed after preserving its specification and methods functions. The statistics-only block was removed from the figure script after moving it to Results6.

This is a source-coverage check, not a claim that regenerated numbers match the old manuscript. Rebuilding the twin analysis with the 10-minute stage threshold can change the reported values.
