# `stats_disp/` — reusable statistical formatters

Small, composable helpers that turn statistical outputs into paper-ready
text. Designed so each figure script can build the exact wording it needs
without the library forcing a sentence template on it.

Keep this folder content agnostic. Cohort names, outcome names, manuscript
sentences and project-specific branching belong in local functions at the
bottom of the relevant analysis script. A helper belongs here when its inputs
and behavior can be reused in another project.

## Layers

1. **Atoms** — format one value as a string in the project's APA-ish style.
   - `p_string(p)` → `".045"` or `"<.001"` (no leading zero, 3 dp)
   - `p_relation_string(p)` → `"= .045"` or `"< .001"` (use after the word `p`)
   - `r_string(r [,dp])` → `".63"` or `"-.05"` (no leading zero, 2 dp default)
   - `t_string(t [,dp])` → `"22.22"` or `"-2.26"` (2 dp default, sign preserved)
   - `d_string(d [,dp])` → `".18"` or `"-1.51"` (strip leading zero only if |d|<1)
   - `n_string(n)` → `"312"`
   - `ci_string([lo hi] [,dp,strip])` → `"[.45, .65]"`
   - `mean_sd_string(m, sd [,dp])` → `"4.20 ± 0.18"`
   - `pct_string(prop [,dp])` → `"86%"`
   - `sig_phrase(p [,alpha])` → `"was statistically significant"` / `"was not statistically significant"`

2. **Fragments** — combine atoms into the parenthetical content of a
   single test. Return a string; never `disp` themselves.
   - `corr_fragment(r, p [,N, NLabel])` → `"r = .63, p < .001, Np = 312"`
   - `ttest_fragment(t, p [,d] [,df])` → `"t = 22.22, p = .032, d = .18, df = 311"`
   - `lme_term_fragment(Model, 'Coefficient')` → `"beta = 0.123, t = 2.34, p = .021, df = 311"`
   - `icc_fragment(icc [,ci] [,p])` → `"ICC = .93 [.90, .95], p < .001"`
   - `bootstrap_within_fragment(out)` → output of `bootstrap_within_diff`
   - `fisher_z_fragment(out)` → output of `compare_corr_fisher`
   - `steigers_z_fragment(out)` → output of `compare_corr_steiger`
   - `falconer_fragment(rMZ, rDZ)` → `"A = .X (X%); C = .X (X%); E = .X (X%)"`, plus the `[A C E]` vector

3. **Sentence assembly** — done **inside each figure script**, by combining
   fragments with prose. Example:
   ```matlab
   FragIota = corr_fragment(rIota, pIota, nBouts, 'bouts');
   FragBeta = corr_fragment(rBeta, pBeta, nBouts, 'bouts');
   FragCmp  = steigers_z_fragment(SteigerOut);
   disp(sprintf(['Iota power correlated with REM bout duration (%s), more strongly\n' ...
       'than beta power did (%s); the difference %s (Steiger''s z, %s).'], ...
       FragIota, FragBeta, sig_phrase(SteigerOut.p), FragCmp));
   ```

## Sample-size notation

Use Np for participant counts and Nr for recording counts in command-window
text and exported tables. In MATLAB figures use N_p and N_r with the TeX
interpreter to render the smaller letters as subscripts. Trace the rows used
to calculate each count: a single selected recording per participant counts
participants; repeated recordings count recordings. Matched nights from the
same person count one participant per pair. Twin pairs, recording pairs,
cycles, and bouts retain explicit unit names rather than Np or Nr.

The fragment helpers and scatterplot helper default to participant counts;
pass NLabel for other units (stat_fragment uses the name-value option
'NLabel'). The correlation-comparison diagnostics default to 'observations'
and accept NLabel as the last positional argument.

## House style

- No leading zero on values bounded in (-1, 1) (`r`, `d` when |d|<1, `p`, ICC).
- `p < .001` rather than `p = 0.000`.
- Two decimals for `r`, `t`, `d`; three for `p` and LME beta.
- Use `±` for SD (Unicode `\xb1`); printed as `\\pm` in LaTeX-friendly text.

## Related

- `functions/stats/disp_mixed_stat.m` — prints an LME term to stdout. Use
  `lme_term_fragment` instead when composing prose.
- `functions/stats/bootstrap_within_diff.m`, `compare_corr_fisher.m`,
  `compare_corr_steiger.m`, `falconers.m` — produce the structs / values
  the fragment formatters consume.
