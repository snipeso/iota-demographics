# iota-demographics

This project aims to describe iota as best as possible. These are the main research questions:
- What does it look like
    - individual differences in frequency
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


## TODO

- hyperpreprocessing that works for both short wake and sleep
- no-processing pipeline based just on fooof
- (with elena):
    - SS: average power by stage topos (average topos + individual peak frequency topos)
    - EK: source
    - SS & EK: figure out kids mris and channel localization
- iota detection pipeline
    - find peaks, check not a harmonic, assign confidence score?
- apply iota detection to twins, send to AM
- apply iota detection to diferent preprocessing different n channels
- megatable of iota (freqency, amp, bandwidth, x stage) in sleep
    - get proportions by age, sex, patients
    - consistency across measurements
- megatable of iota for wake tasks
    - compare to sleep in kispi data
- polish scripts for transitions; look at amsterdam microarousals
- iota across REM bouts


## Datasets

KISPI
- SleepLearning (Dataset2008)
- Providence (Dataset2009)
- ADHD (Dataset2010)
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
- Eus van Someren
- Leila Tarokh
- Reto Huber
- Thomas Andrillon