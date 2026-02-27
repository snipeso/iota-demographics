# iota-demographics

This project aims to describe iota as best as possible. These are the main research questions:
- What does it look like
    - individual differences in frequency
    - burst morphology (average duration, spread across channels, not harmonic)
    - consistency across measurements

- Who has it
    - proportion by age
    - sex differences
    - controls vs insomnia vs adhd
    - genetic component (twins)
- When does it occur
    - relationship to stages, transitions, microarousals
    - repeated measures
    - wake tasks
    - homeostasis or so across sleep?

- Where does it come from (source localization)
- How does it relate to other oscillations
    - more or less likely to co-occur on interindividual level? Frequency correlates?
    - timing; correlation in time
- detectability
    - hyper preprocessing vs no processing
    - high density vs 10-20 vs F3-F4
    - in REM, 1 min, 5 min, 1 bout, whole night


## The code

### Scripts 1: loading the data
These are all the scripts that make data from different location have the same final format: a single mat file, with variables:
- EEG (eeglab structure) with data at 200 Hz, 50 Hz low-pass filter
- Scoring a number array with codes: REM: 1, wake: 0, N1: -1, N2: -2, N3: -3

#### Prep 1: Children's hospital data

These scripts were used to create a copy of sleep EEG data from the Children's Hospital of Zurich. The data is filtered at 50 Hz so that it can be downsampled to 200 Hz so it doesn't weigh too much.



### dependencies
https://github.com/bids-standard/bids-matlab
https://github.com/coxroy/sleeptrip.git + `st_defaults`

curve fitting toolbox
signal processing toolbox



## TODO

### preprocessing paper

- create preprocessing pipeline
    - should work for both sleep and wake!
- create function for selecting peak
    - find peaks, check not a harmonic, assign confidence score?
- create function for processing sleep onset
- check matlab fooof!
- when removing ICA components; plot them and save plot for human inspection

To try: identify eyes with wake; remove from all; look at stage-specific spectral power of removed components#


TODO: to interpolate from 256 to 128 (when the time comes at the end of preprocessing!):
```
EEGshort.chanlocs = normalize_chanlocs_struct(EEGshort.chanlocs, [126 31], [69 202], [202, 81]);
tic;EEG2 = pop_interp(EEGshort, Chanlocs128Norm);toc;
EEG2 = pop_select(EEG2, 'channel', find(~contains({EEG2.chanlocs.labels}, 'E')));

```
TODO:

- create preprocessing pipeline
- create function for selecting peak
- create function for processing sleep onset
- check matlab fooof!

### main

- (with elena):
    - SS: average power by stage topos (average topos + individual peak frequency topos)
    - EK: source
    - SS & EK: figure out kids mris and channel localization
- apply iota detection to twins, send to AM
- apply iota detection to diferent preprocessing different n channels
- megatable of iota (freqency, amp, bandwidth, x stage) in sleep
    - get proportions by age, sex, patients
    - consistency across measurements
- megatable of iota for wake tasks
    - compare to sleep in kispi data
- polish scripts for transitions; look at amsterdam microarousals
- iota across REM bouts
- cycle-by-cycle
- topographies by frequency range (25-30, 30-35, 35-40, 40-45)


## Datasets
KISPI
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

Amsterdam
- insomnia + controls

Bern
- twins


## Paper
Authors:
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
- look at cleveland dataset with US line noise, to see how far up the gamma range iota goes?