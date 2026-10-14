# Citation and targeted fact-check findings

## Table 1 and bibliography

### P0181 — cited 2020 CLAS paper is absent from the reference list

**Quote:** Table 1, Zurich 2019b row: “Krugliakova et al. (2020)”.

**Evidence:** [Krugliakova et al. (2020), PubMed record](https://pubmed.ncbi.nlm.nih.gov/32606321/) identifies the article as “Changes in cross-frequency coupling following closed-loop auditory stimulation in non-rapid eye movement sleep,” *Scientific Reports* 10:10628, DOI 10.1038/s41598-020-67392-w. The bibliography instead has [Krugliakova et al. (2022)](https://pubmed.ncbi.nlm.nih.gov/35185455/), “Boosting Recovery During Sleep by Means of Auditory Stimulation.”

**Problem:** The table's Krugliakova 2020 reference has no corresponding bibliography entry. The bibliography includes a different Krugliakova paper from 2022, so the table’s cited author-year cannot be resolved from the reference list. The 2020 paper is directly about closed-loop auditory stimulation during NREM sleep and is a plausible source for this row; confirm the row's intended dataset provenance before substituting it.

**Suggested correction:** Add the full 2020 reference if it is the intended source for Zurich 2019b. Keep the 2022 reference where it supports the separate studies cited in P0241.

### P0229 — Christensen et al. (2019) cited in Table 1 is absent from the reference list

**Quote:** Table 1, Amsterdam 2017 row: “Christensen et al. (2019)”.

**Evidence:** [Christensen et al. (2019), Frontiers in Neuroscience](https://www.frontiersin.org/journals/neuroscience/articles/10.3389/fnins.2019.00598/full), “Data-Driven Analysis of EEG Reveals Concomitant Superficial Sleep During Deep Sleep in Insomnia Disorder,” DOI 10.3389/fnins.2019.00598.

**Problem:** No Christensen et al. 2019 entry appears in bibliography P0322–P0393. The primary paper is an Amsterdam/NIN insomnia EEG study, so it may be the intended source, but the table entry cannot currently be resolved to a bibliography record.

**Suggested correction:** Add the full reference if it is the intended source for the Amsterdam 2017 row, or replace the table citation with the correct dataset source.

## Source/claim relevance checks

### P0100 — Wong et al. (2026) does not appear to support the wake-versus-REM alpha comparison

**Quote:** “Alpha is found in both wake and REM sleep in occipital channels … although REM alpha is slightly slower than wake alpha (Cantero and Atienza, 2000; Wong et al., 2026).”

**Evidence:** [Wong et al. (2026), bioRxiv preprint](https://www.biorxiv.org/content/10.64898/2026.02.09.704679v1). Its stated analysis compares phasic and tonic REM EEG; it does not identify a wake-vs-REM alpha-frequency comparison. [Cantero and Atienza (2000)](https://pubmed.ncbi.nlm.nih.gov/10802463/) is specifically about alpha bursts during REM sleep.

**Problem:** Wong et al. appears unrelated to the specific comparison of alpha frequency between wake and REM. The claim may be supported by Cantero and Atienza or another source, but I could not verify that from the accessible record. The bibliography entry P0391 also omits the preprint server and DOI, leaving the source less traceable than the other entries.

**Suggested correction:** Verify the wake-versus-REM frequency claim against the cited primary paper(s); remove Wong et al. if it only supports phasic/tonic REM results. If retained, identify it as a bioRxiv preprint and include its DOI.

## Mechanical citation-reference consistency check

Parsed Zotero item metadata for the 72 citation-bearing manuscript paragraphs. All 52 unique Zotero-cited author/year pairs have a corresponding author/year in bibliography P0322–P0393. The two unresolved author-year references found in the manuscript text are the Table 1 entries P0181 and P0229 above. This check establishes author/year presence, not full source support for every claim.

## Coverage and limitations

Checked the metadata/title relevance for the citation groups on REM EEG, iota/phasic REM, aperiodic activity, thalamic oscillations, twin EEG/heredity, developmental EEG, insomnia, infant oscillations, and specparam/software. The AASM description (P0035), direct iota/phasic REM support (P0036), infant broadband ~30 Hz observation with uncertainty appropriately stated (P0105), and specparam algorithm/implementation citations (P0274) appear relevant. Other cited studies were screened by their metadata/title and appear plausible for their attached methods or dataset descriptions; source-by-source verification was limited to potentially mismatched cases above. No speculative explanation was treated as an error solely because its citation does not prove the hypothesis.
