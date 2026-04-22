# iota-demographics

This project aims to characterize iota oscillations as comprehensively as possible across a range of datasets, populations, and conditions.

## Research questions

**What does it look like?**
- Individual differences in frequency
- Burst morphology (average duration, spread across channels, not harmonic)
- Consistency across measurements

**Who has it?**
- Proportion by age
- Sex differences
- Controls vs insomnia vs ADHD
- Genetic component (twins)

**When does it occur?**
- Relationship to sleep stages, transitions, and microarousals
- Repeated measures
- Wake tasks
- Homeostasis across sleep

**Where does it come from?**
- Source localization

**How does it relate to other oscillations?**
- Co-occurrence at the interindividual level; frequency correlates
- Timing correlations

**How detectable is it?**
- Heavy preprocessing vs none
- High-density vs 10-20 vs F3-F4
- In REM, 1 min, 5 min, 1 bout, whole night

## Pipeline

| Folder | Purpose |
|--------|---------|
| `scripts1_LoadingData` | Load raw EEG from each dataset into a common format |
| `scripts2_PreprocessingBasic` | Artefact detection and basic signal preprocessing |
| `scripts3_PreprocessingICA` | ICA-based component removal |
| `scripts4_Analysis` | Main analyses and figures |
| `scripts_Twins` | Twin-specific analyses |

See the README in each folder for details.

## Dependencies

- [sleeptrip](https://github.com/coxroy/sleeptrip) — call `st_defaults` before running anything
- [bids-matlab](https://github.com/bids-standard/bids-matlab)
- oscip, sprep, chART — sibling repos in `../`
- MATLAB toolboxes: Signal Processing, Curve Fitting

## Datasets

**KISPI**
- SleepLearning (Dataset2008)
- Providence (Dataset2009)
- ADHD (Dataset2010)
- Synhom (Dataset2011)
- EmoReact (Dataset2013)
- BMSAdults (Dataset2016)
- BMS (Dataset2017)
- BMSSL (Dataset2019a)
- Rebound (Dataset2019b)
- EPISL (Dataset2020)

**Amsterdam** — insomnia + controls

**Bern** — twins

## TODO

### Preprocessing pipeline
- Create preprocessing pipeline (should work for both sleep and wake)
- Create function for selecting peak (find peaks, check not harmonic, assign confidence score)
- Create function for processing sleep onset
- Check MATLAB FOOOF
- When removing ICA components: plot and save for human inspection

**Channel interpolation (256 → 128, when needed):**
```matlab
EEGshort.chanlocs = normalize_chanlocs_struct(EEGshort.chanlocs, [126 31], [69 202], [202, 81]);
EEG2 = pop_interp(EEGshort, Chanlocs128Norm);
EEG2 = pop_select(EEG2, 'channel', find(~contains({EEG2.chanlocs.labels}, 'E')));
```

### Main analyses
- (with Elena): average power by stage topos; individual peak frequency topos
- (with Elena): source localization
- (with Elena + EK): figure out kids MRIs and channel localization
- Apply iota detection to twins → send to AM
- Apply iota detection across different preprocessing / channel counts
- Megatable of iota (frequency, amplitude, bandwidth, by stage) in sleep
  - Proportions by age, sex, patient group
  - Consistency across measurements
- Megatable of iota for wake tasks; compare to sleep in KISPI data
- Polish scripts for transitions; look at Amsterdam microarousals
- Iota across REM bouts
- Cycle-by-cycle analysis
- Topographies by frequency range (25–30, 30–35, 35–40, 40–45 Hz)

## Authors

- Elena Krugliakova
- Anjela Markovic
- Valeria Jaramillo
- Carina Volk
- Sven Leach
- Roy Cox
- Salome Kurth
- Sara Fattinger
- Eus van Someren
- Leila Tarokh
- Reto Huber
- Thomas Andrillon
- Fiona Pugin?
- Ines Wilhelm?

## Maybe

- Cleveland dataset (US line noise) — to see how far into the gamma range iota extends
