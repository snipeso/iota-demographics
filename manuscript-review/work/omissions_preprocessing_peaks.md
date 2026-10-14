# Methods omissions: preprocessing and peak selection

Scope: latest saved manuscript extraction at `manuscript-review/work/omissions_snapshot/manuscript.txt` (539 paragraphs). These are current-source behaviors that appear absent from the Methods, Results, and captions. The code is executable evidence for the present repository state; without run logs or a frozen commit, it does not establish that these exact settings generated the historical manuscript results.

## Candidate additions

### 1. Detection-only filtering

- **Suggested insertion:** Methods, after P0270 (“Artefacts 1-3 were detected with Cz reference…”), before P0271.
- **Searchable anchor:** P0265–P0271, time-domain artefact detection.
- **Why it matters:** The non-ICA time-domain detector operates on a filtered copy. Its low-frequency high-pass and mains/harmonic rejection affect which data are labeled artefactual, while this filtering is not applied to the EEG used for spectral analysis. P0291 mentions European 50-Hz line noise as a reason to omit gamma, but does not disclose the detector-only filtering.
- **Code evidence:** [`automatically_detect_artefacts.m`](/Users/sophia/Documents/Code/iota-demographics/functions/eeg/automatically_detect_artefacts.m:10) applies a 0.5-Hz high-pass and line filter to `EEG_arti`; line frequency is 50 Hz for KISPI/NIN in [`commonParameters.m`](/Users/sophia/Documents/Code/iota-demographics/commonParameters.m:26). [`light_eeg_preprocessing.m`](/Users/sophia/Documents/Code/iota-demographics/functions/eeg/light_eeg_preprocessing.m:21) masks artifacts and rereferences the analysis EEG without these filters. The filter removes the mains frequency and harmonics (sleep-prep [`line_filter.m`](/Users/sophia/Documents/Code/sleep-prep/+sprep/+eeg/line_filter.m:8)).
- **Possible factual sentence:** “For time-domain artifact detection, a copy of the EEG was high-pass filtered at 0.5 Hz and filtered at the dataset’s line-noise frequency and its harmonics (50 Hz for the Zurich and Amsterdam datasets); these filters were not applied to the EEG used for spectral analysis.”

### 2. Minimum clean data per stage and channel

- **Suggested insertion:** Methods, after P0284, which describes channel- and epoch-averaged spectra, or after P0289, which describes the channel-specific maximum-peak spectra.
- **Searchable anchor:** P0251 reports the whole-recording requirement of 10 minutes of clean REM; P0284/P0289 describe stage-specific spectra without a per-stage/channel minimum.
- **Why it matters:** Stage-specific channel spectra and downstream peaks are unavailable for channels with less than 10 minutes of clean scored data in that stage. This is distinct from the P0251 whole-night REM inclusion criterion and changes which channels can contribute to stage-specific peak analyses.
- **Code evidence:** [`commonParameters.m`](/Users/sophia/Documents/Code/iota-demographics/commonParameters.m:111) sets `MinStageMinutes = 10`; [`Analysis3_DetectMaxPeaksByBand.m`](/Users/sophia/Documents/Code/iota-demographics/scripts4_Analysis/Analysis3_DetectMaxPeaksByBand.m:71) converts that to a stage-specific epoch minimum and passes it to [`periodic_stage_power.m`](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+compute/periodic_stage_power.m:25). [`average_stages.m`](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+utils/average_stages.m:24) skips a stage with fewer than that many scored epochs and sets an individual channel’s spectrum to NaN if it has fewer than that many non-NaN (clean) epochs (lines 30–34).
- **Possible factual sentence:** “For stage-specific, channel-level spectra and peak detection, a channel contributed only when it had at least 10 minutes of clean data in that scored stage.”

### 3. Peak search falls back to the next candidate

- **Suggested insertion:** Methods, after P0290, following the cross-channel support criterion.
- **Searchable anchor:** P0290 (“For the maximum peak to be considered a true iota peak…”); the same selection overview appears in Results P0050 and Figure 2 caption P0054.
- **Why it matters:** The selection is not a single test of the largest peak followed by acceptance/rejection. Candidates are tested in descending amplitude order until one passes, so a lower-amplitude candidate can become the reported maximum when the strongest candidate fails support. This fallback can change whether a recording has a detected peak and which peak is selected.
- **Code evidence:** [`peaks_by_band_by_stage.m`](/Users/sophia/Documents/Code/eeg-oscillations/+oscip/+detect/peaks_by_band_by_stage.m:79) sorts candidates by amplitude; lines 84–96 remove and test each candidate in turn, continuing while no candidate has passed.
- **Possible factual sentence:** “Candidates were tested in descending amplitude order; if the largest candidate failed the support criterion, the next-largest candidate was tested until one passed or no candidate remained.”

## Coverage summary

The latest Methods already disclose the KISPI/NIN low-pass and downsampling in the dataset paragraphs, the NIN montage interpolation (P0247), the whole-recording clean-REM inclusion rule (P0251), epoch-level artifact thresholds and rereferencing (P0265–P0271), spectral smoothing and specparam settings (P0273–P0278), edge-channel exclusion and spectral averaging (P0284), peak prominence/distance and bandwidth procedure (P0285), and the cross-channel support threshold (P0290). These were not repeated as omissions. The detector-only filter branch, stage/channel clean-data minimum, and descending-candidate fallback are not described elsewhere in the latest extracted Methods, Results, or captions. No claim is made that the current repository necessarily matches the exact historical analysis run.
