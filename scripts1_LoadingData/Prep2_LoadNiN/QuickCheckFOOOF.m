EEG = pop_reref(EEG, []);

%%

WelchWindowLength = 4;
WelchOverlap = 0.5;

Parameters.FOOOF.FrequencyRange = [2 45]; % frequencies over which to fit the model
Parameters.FOOOF.MeanSmoothSpan = 2;
Parameters.FOOOF.MedianSmoothSpan = 3;
Parameters.FOOOF.MaxError = .10;
Parameters.FOOOF.MinRSquared = .97;
Parameters.FOOOF.peak_width_limits = [.5 20];
FrequencyRange = [2 45];
MaxError = .1;
MinRSquared = .98;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

ScatterPlotDotSize = 5; % dots are sized based on periodic peak amplitude, but this scales the whole range
ScatterPlotDotTransparency = .2;
xLog = false;
yLog = false;

ScoringIndexes = -3:1;
ScoringLabels = {'n3', 'n2', 'n1', 'w', 'r'};


Data = double(EEG.data);
SampleRate = EEG.srate;
Chanlocs = EEG.chanlocs;

EpochLength = 30;



% calculate power
[EpochPower, Frequencies] = oscip.compute_power_on_epochs(Data, ...
    SampleRate, EpochLength, WelchWindowLength, WelchOverlap);

Scoring = oscip.utils.fix_off_by_one_scoring(Scoring, size(EpochPower, 2), 2);


% smooth signal so FOOOF works more smoothly
SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan);
SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth


% run FOOOF
[Slopes, Intercepts, FooofFrequencies, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
    = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, FrequencyRange, MaxError, MinRSquared, AdditionalParameters);


PeriodicPower = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors);

close all

oscip.plot.temporal_overview(squeeze(mean(PeriodicPower,1, 'omitnan')), ...
    FooofFrequencies, EpochLength, Scoring, ScoringIndexes, ScoringLabels, Slopes, [], [])

oscip.plot.frequency_overview(PeriodicPower, FooofFrequencies, PeriodicPeaks, ...
    Scoring, ScoringIndexes, ScoringLabels, ScatterPlotDotSize, ScatterPlotDotTransparency, xLog, yLog)

figure
oscip.plot.histogram_stages(squeeze(Slopes(11, :, :)), Scoring, ScoringLabels, ScoringIndexes)




Bands = struct();
Bands.Delta = [0.5 4];
Bands.Theta = [4 8];
Bands.Alpha = [8 12];
Bands.Sigma = [12 16];
Bands.Beta = [16 26];
Bands.Iota = [26 36];
Bands.Gamma = [36 45];

BandLabels = fieldnames(Bands);

PeriodicPower2 = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors);
EpochPower2 = oscip.keep_only_clean_epochs(EpochPower, Slopes, Intercepts, RSquared, Errors);


%%
PeriodicPowerBands = oscip.average_power_band_by_stage(PeriodicPower2, Scoring, ScoringIndexes, FooofFrequencies, Bands);
% PeriodicPowerBands = oscip.average_power_band_by_stage(log(EpochPower2), Scoring, ScoringIndexes, Frequencies, Bands);


oscip.plot.all_band_topoplots(permute(PeriodicPowerBands, [4 1 2 3]), Chanlocs, ScoringLabels, BandLabels)

