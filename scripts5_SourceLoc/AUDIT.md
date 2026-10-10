# Source reconstruction audit — 2026-10-10

Requested after source spectra appeared nearly indistinguishable. This is a read-only numerical inspection of the saved P216_EPISL_Session2 ICA output and a source-code/methods review. No MATLAB pipeline execution or methodological changes were made during this audit.

## What the saved output shows

Reconstruction file: `Z:\HBN - E\KISPISleep\Processed\SourceLoc\ICA\SourceReconstruction\P216_EPISL_Session2_ICA.mat`. Spectra were read from the corresponding SourcePower file using MATLAB's bundled HDF5 library through Python, without starting MATLAB.

- Weight matrix: 5124 cortical locations by 106 EEG channels. 5123 rows are finite and unique; one location has no usable filter.
- Saved covariance rank: 100. Mean across covariance channels is effectively zero (relative norm of channel sums 3.69e-14), consistent with average referencing.
- First three sensor-covariance eigenvalues explain 41.6%, 28.1%, and 14.7% of variance: 84.4% combined.
- Across approximately 200 systematically sampled usable locations, absolute pairwise filter cosine similarities have median0.132 and 90th percentile0.458. Predicted source time-series correlation, computed from W*C*W', has median absolute0.161 and 90th percentile0.574. This describes the covariance-band data, not the entire broadband recording.
- Saved EpochPower has401 frequency bins,90 epochs and5124 locations (HDF5 order reverses MATLAB dimensions). All selected20-s epochs are represented.
- For205 systematically sampled locations, correlations between epoch-mean log10 spectra over2–45Hz have median0.992 and 10th percentile0.982. Similar spectral shapes are real, but do not mean identical time series or copied filters.
- Raw power levels vary substantially: 10th/90th percentile of each location's median2–45Hz power differ by approximately8.9-fold. These are unnormalized source-output units, not calibrated physical current power.

The user's plot, `plot(Frequencies, squeeze(mean(EpochPower,2,'omitnan')),...)`, is dimensionally correct for the source-by-epoch-by-frequency array. It does not perform an FFT. Thousands of curves on log axes emphasize shared broadband slope and obscure differences.

## Comparison with the primary method

[Stern et al.2026, methods2.4](https://onlinelibrary.wiley.com/doi/full/10.1111/psyp.70345) uses individual MEG/MRI registration, a single-shell head model and1-cm volume grid, LCMV with10% regularization, then aperiodic-RMS normalization and spectral/spatial peak plus burst criteria. Our implementation retains LCMV/10% but uses EEG, standard three-layer BEM, manufacturer template electrodes and a5124-vertex cortical mesh. The pilot estimates epoch-Welch/parcel periodic spectra; it does not implement sBOSC's normalization or spatial/burst detector. These are deliberate adaptations, not an exact replication. The paper links the necog-UAM organization; an exact sBOSC code revision could not be retrieved during this audit. Do not claim original code was verified or copied.

## Toolbox implementation checks

- **Average reference: no confirmed mismatch for this head model.** Initial inspection of ft_compute_leadfield suggested the identity Electrodes.tra would bypass average referencing. Deeper inspection ruled this out for standard_bem: its type is dipoli with a3000-by3000 system matrix and no headmodel.tra. ft_prepare_vol_sens's BEM branch projects the retained electrodes and average-references the interpolated model matrix before leadfield evaluation. The present identity electrode transform therefore preserves an already referenced model. [EEG reference guidance](https://www.fieldtriptoolbox.org/tutorial/source/beamformer_lcmv/). This tutorial is marked draft; installed source code was checked as well.
- **Rank and regularization: no confirmed bug.** ft_inv's default Lavrentiev implementation truncates to kappa singular vectors and adds lambda within those vectors. Supplying covariance rank plus10% lambda does not restore removed ICA/reference dimensions.
- **Channel order: no obvious bug.** Prep2 checks leadfield channel order. ft_sourceanalysis also reorders precomputed leadfields to the timelock labels. Analysis1 loads the same clean recording used for the weights. This is a code check, not a new runtime channel-label comparison.
- **Fixed orientation:** with default weightnorm='no', FieldTrip selects the maximum-variance orientation at each location. This is not a cortical-normal constraint. Broadband maximum-variance orientation can favor dominant shared spectral components; it does not guarantee iota-specific separation.
- **Normalization:** our default leadfield normalize='no' and LCMV weightnorm='no' give unit-gain estimates with location-dependent sensitivity. The [PracticalMEEG tutorial](https://www.fieldtriptoolbox.org/workshop/practicalmeeg2025/handson_sourceanalysis/) explicitly uses unitnoisegain; the [oscillatory-source tutorial](https://www.fieldtriptoolbox.org/tutorial/source/beamformer/) discusses depth normalization when no baseline contrast is available. These are different estimators/options, not an automatic substitute for Stern's approach. Multiplying an already reconstructed signal by a constant changes amplitude but cannot fix its spectral shape. Re-estimating unitnoisegain can also change the chosen orientation. Our periodic log-spectrum residual removes frequency-independent gain, so raw-power bias must not be equated with an inevitable bias of the same size in the final periodic metric.
- **Geometry:** all128 manufacturer electrodes initialize from fiducials, fit the template scalp and project onto it before selecting recording channels. This is an approximate template fit, not digitized participant geometry. A single crowded3-D PNG cannot validate orientation/fit comprehensively; check labeled lateral/front/top views before interpreting spatial results. Cortex positions, head model and atlas are all configured in MNI-mm.
- **Power:** oscip.compute_power_on_epochs operates on continuous source-by-time data; its NaN handling preserves missing source rows. The unused endpoint column lets its current indexing include the final complete epoch. The saved90 epochs confirm no endpoint loss in this inspected output. No repeated-source assignment was found.

## Interpretation and next checks

There is no evidence here that all sources were replaced with the same signal, nor a confirmed reference/rank inversion bug. Likely contributors to common spectral shape are shared aperiodic background, spatial leakage/template uncertainty, and broadband covariance/maximum-variance orientation. These are hypotheses; high eigenvalue concentration alone cannot prove which one causes the observation.

Before changing the primary estimator:

1. Compare a few well-separated locations after aperiodic removal, especially within each recording's iota band, rather than all raw spectra at once. Do not treat low broadband correlation or visible peaks as proof of accurate localization.
2. Validate electrode/head/cortex alignment with readable labeled views.
3. Run a known-source forward/inverse recovery test using the same EEG model and cleaning/reference subspace. This tests localization rather than visual distinctiveness of spectra.
4. As sensitivity analyses, compare current broadband LCMV against iota-band covariance and noise-normalized LCMV, or frequency-specific DICS. Keep these distinct from the primary pipeline; narrowing covariance changes the question and is not a Stern replication.

No reconstruction/filter parameters were changed in response to this audit. Report similarity as a descriptive property; no test of statistically significant spectral differences was performed.
