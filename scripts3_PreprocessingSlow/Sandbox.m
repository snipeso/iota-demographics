
clear
clc
close all

% load('D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\P223_EPISL_Session1.mat')%  really bad participant
% LineNoise = 50;
% EpochLength = 20;

% load('E:\Sleep\Preprocessed\Specparam\MAT\Providence\P158_Providence_Session1.mat')
% LineNoise = 60;
% EpochLength = 20;


load('F:\data_nin\Preprocessed\Specparam\MAT\ercp\ercp1007_ercp_Session1.mat')
LineNoise = 50;
EpochLength = 30;


% load('D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\P188_EPISL_Session1.mat')


% Find selction of REM sleep with lowest average amplitude in all channels
% but front ones
NotEEG = [49 56 107 113 126 127];
EEG = pop_select(EEG, 'nochannel', NotEEG);
% Artefacts(NotEEG, :) = [];

StartTime = tic;

% remove drifts (in case not all recordings had high-pass filter)
% EEG = sprep.detrend_median(EEG, 10); % some datasets had a high-pass filters; others not, so doing this always
EEG = pop_eegfiltnew(EEG, 0.5, []); % filter to frequency range of interest; this is so big artifact detection detects artefacts in relevant ranges
EEG = sprep.line_filter(EEG, LineNoise, false);


% NB: both these steps have to be done before any rereferencing, but after
% filtering!
ArtefactsBig = sprep.detect.big_artefacts(EEG);
ArtefactsFlat = sprep.detect.flatishlines(EEG);
ArtefactsDisconnected = sprep.detect.disconnected_channels(EEG, EpochLength);

% set the really big artefacts to zero because they can spread their evil
% to other channels during rereferencing
EEG_arti = sprep.eeg.zero_artefacts(EEG, ArtefactsBig);

% the remaining detectors use average reference
ArtefactsMuscle = sprep.detect.muscle_bursts(EEG_arti);
% ArtefactsMuscle = sprep.detect.artifacts_based_on_complexity(EEGSemiClean, ArtefactsMuscle); % In general include; for iota, skip so that its not accused of being responsible

[~, ArtefactsCorrelation, ArtefactsDifference] = sprep.detect.bad_channels_based_on_neighbors(EEG_arti);
EndTime = toc(StartTime);

%%% Join all artefacts

AllArtefacts = {ArtefactsMuscle, ArtefactsCorrelation, ArtefactsDifference, ArtefactsBig,  ArtefactsFlat, ArtefactsDisconnected};
ArtefactLabels = {'Muscle', 'Correlation', 'Difference', 'Big', 'Flat', 'Unplugged'};
sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, cd, 'test2', EndTime);

% TODO function that:
% - gets R, D, and CorrC
% - ignores allso D from correlated segments
% - combines R & D with thresholds to create artefact

% TODO: only after combing all artefacts do the edges to median thing


Artifacts = ArtefactsMuscle | ArtefactsCorrelation | ArtefactsDifference | ArtefactsBig | ArtefactsFlat | ArtefactsDisconnected;
sprep.plot.artefacts(EEG, Artifacts)

EpochLength = 20;
WelchWindowLength = 4;
WelchOverlap = 0.5;

[EpochPower, Frequencies] = oscip.compute_power_on_epochs(EEG.data, ...
    EEG.srate, EpochLength, WelchWindowLength, WelchOverlap);

% assemble artefacts downsampled to scoring

ScoringLabels = {'n3', 'n2', 'n1', 'w', 'r'};
ScoringIndexes = -3:1:1;

EpochLength = 20;
SampleRate = EEG.srate;

AllArtefactsScoring = sprep.resample_artifacts(AllArtefacts, SampleRate, EpochLength, size(EEG.data, 2), numel(Scoring));

sprep.diagnose.improved_power(EpochPower, Frequencies, Scoring, ScoringLabels, ScoringIndexes, ...
    AllArtefactsScoring, ArtefactLabels)

%%

MergedScoring = sprep.merge_artefacts(AllArtefactsScoring);
PowerWithout = sprep.remove_artefacts(EpochPower, MergedScoring);

oscip.plot.temporal_overview(log(squeeze(PowerWithout(55, :, :))),Frequencies, EpochLength, Scoring, ScoringIndexes, ScoringLabels)

%%

% TODO:
% - run ICA on night in 3rds, , N2/3 and W/R/N1
% - include something that keeps track of how much of the data has a given
% artefact, and how much is unique?

% REM
% Start = 16440;
% End = 17153;
% EEGcut = pop_select(EEG_ch, 'time', [Start, End]);

% N3:
% Start  =2600;
% End = 3250;
% EEGcut = pop_select(EEG_ch, 'time', [Start, End]);

% wake
% EEGcut = pop_select(EEG, 'time', [12, 70; 95 143; 330 700]);

EEGcut = pop_select(EEG, 'time', [3000 3300]);

AllcutArtefacts = sprep.complete_artefact_detection(EEGcut);
ArtefactsData = EEGcut.data;   
ArtefactsData(AllcutArtefacts==0) = nan;
sprep.plot.eeglab_scroll(EEGcut, ArtefactsData)

% TODO: adjust edges of overlapping artefacts

%%

DSArtefacts = sprep.resample_matrix(AllcutArtefacts, 1/EEG.srate, 1, EEG.srate, size(EEGcut.data, 2)); % downsample just a bit so that the edges align somewhat
[EEGcut, interpolatedPoints] = sprep.interpolate_artefacts(EEGcut, DSArtefacts, 1);


%%

% N2
% EEGcut = pop_select(EEG_ch, 'time', [1150 1344; 1420 1790]);


% All
% EEGcut = pop_select(EEG_ch, 'time', [12 70; 95 143; 330 700; 1150 1344; 1420 1790; 2600, 3250; 16440 17153]);

% Wake & REM
% EEGcut = pop_select(EEG_ch, 'time', [12, 70; 95 143; 16440 17153]);


% notch filter 50 Hz
% EEGn = sprep.line_filter(EEGcut, 50);

% HP filter at 3 Hz (do as late as possible so can re-use processing)
high_pass = 2;
hp_stopband = 1;


% EEG_filt = EEGcut;
EEG_filt = sprep.highpass_eeg(EEGcut, high_pass, hp_stopband);


% EEG = add_cz(EEG); % TODO in final cut

EEGr = pop_reref(EEG_filt, []);


% MinTime = P.MinTime; % minimum time to keep data in seconds % TODO periodically


EEG_ica = sprep.eeglab_ica(EEGr);

Top = sprep.top_components_by_category(EEG_ica);

pop_selectcomps(EEG_ica, 1:35)

Pix = get(0,'screensize');
tmpdata = eeg_getdatact(EEG_ica, 'component', 1:121);
eegplot( tmpdata, 'srate', EEG.srate,  'spacing', 5, 'dispchans', 40, ...
'winlength', 20, 'position', [0 0 Pix(3) Pix(4)*.97], ...
'limits', [EEG_ica.xmin EEG_ica.xmax]*1000);


RemoveComps = [2, 3, 4]; % 1:Brain, 2:Muscle, 3:Eye, 4:Heart, 5:Line Noise, 6:Channel Noise, 7:Other
Rejects = ismember(Top, RemoveComps);
EEGr = EEG_ica;
EEGr.data = EEGcut.data;
EEGr.reject.gcompreject = Rejects';
badcomps = find(Rejects);

ICLean = pop_subcomp(EEGr, badcomps);

pop_eegplot(ICLean)
%% apply to whole night


EEGfullr = pop_reref(EEG, []);

Data = EEG_ica;

Data.data = EEGfullr.data;

Data = eeg_checkset(Data);


RemoveComps = [2, 3, 4]; % 1:Brain, 2:Muscle, 3:Eye, 4:Heart, 5:Line Noise, 6:Channel Noise, 7:Other

Rejects = ismember(Top, RemoveComps);
Data.reject.gcompreject = Rejects';

badcomps = find(Data.reject.gcompreject); % get indexes of selected components
CleanFullData = pop_subcomp(Data, badcomps);


%%
SampleRate = EEG.srate;
EpochLength = 20;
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

% MaxError = .5;
% MinRSquared = .5;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;


ScatterPlotDotSize = 5; % dots are sized based on periodic peak amplitude, but this scales the whole range
ScatterPlotDotTransparency = .2;
xLog = false;
yLog = false;

ScoringIndexes = -3:1;
ScoringLabels = {'n3', 'n2', 'n1', 'w', 'r'};

% [EpochPower, Frequencies] = oscip.compute_power_on_epochs(CleanFullData.data, ...
%     SampleRate, EpochLength, WelchWindowLength, WelchOverlap);


% [EpochPower, Frequencies] = oscip.compute_power_on_epochs(Data.data, ...
%     SampleRate, EpochLength, WelchWindowLength, WelchOverlap);

[EpochPower, Frequencies] = oscip.compute_power_on_epochs(EEG5.data, ...
    SampleRate, EpochLength, WelchWindowLength, WelchOverlap);


% smooth signal so FOOOF works more smoothly
SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan);
SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth


% run FOOOF
[Slopes, Intercepts, FooofFrequencies, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
    = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, FrequencyRange, MaxError, MinRSquared, AdditionalParameters);
PeriodicPower = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors);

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

% PeriodicPowerBands = oscip.average_power_band_by_stage(PeriodicPower2, Scoring, ScoringIndexes, FooofFrequencies, Bands);
PeriodicPowerBands = oscip.average_power_band_by_stage(log(EpochPower2), Scoring, ScoringIndexes, Frequencies, Bands);

oscip.plot.all_band_topoplots(permute(PeriodicPowerBands, [4 1 2 3]), Data.chanlocs , ScoringLabels, BandLabels)





%%



% load('D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\P218_EPISL_Session1.mat') % fragmented REM
% load('D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\P201_EPISL_Session1.mat') % fragmented wake
load('D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\P201_EPISL_Session1.mat') % pre-post wake


%%
NotEEG = [49 56 107 113 126 127];
EEG = pop_select(EEG, 'nochannel', NotEEG);

EEG = pop_eegfiltnew(EEG, 0.5, []); % filter to frequency range of interest; this is so big artifact detection detects artefacts in relevant ranges
EEG = sprep.line_filter(EEG, 50, false);

AllArtefacts = sprep.complete_artefact_detection(EEG);
EpochLength = 20;
AllArtefactsScoring = sprep.resample_matrix(AllArtefacts, 1/EEG.srate, EpochLength, EEG.srate, size(EEG.data, 2), numel(Scoring));


ScoringSimple = sprep.utils.assign_n1_to_previous_score(Scoring);

% identify bad channels that 
Stage = 0;
WakeBadArtefacts = sprep.utils.remove_channel_or_window(AllArtefactsScoring(:, Scoring==Stage), 0.1);

high_pass = 2;
hp_stopband = 1;

EEG_filt = sprep.highpass_eeg(EEGn, high_pass, hp_stopband);


% EEG = add_cz(EEG); % TODO in final cut

EEGr = pop_reref(EEG_filt, []);


% MinTime = P.MinTime; % minimum time to keep data in seconds % TODO periodically


EEG_ica = sprep.eeglab_ica(EEGr);


Top = sprep.top_components_by_category(EEG_ica);


Data = EEG_ica;

Data.data = EEGfullr.data;

Data = eeg_checkset(Data);


RemoveComps = [2, 3, 4]; % 1:Brain, 2:Muscle, 3:Eye, 4:Heart, 5:Line Noise, 6:Channel Noise, 7:Other

Rejects = ismember(Top, RemoveComps);
Data.reject.gcompreject = Rejects';

badcomps = find(Data.reject.gcompreject); % get indexes of selected components
CleanFullData = pop_subcomp(Data, badcomps);




%%


EpochLength = 20;
HjorthEpochLength = 4;
ArtefactsHjorth = sprep.detect.hjorth_outliers(EEG, Scoring, EpochLength);

ArtefactsHjorthUpSampled = sprep.resample_matrix(ArtefactsHjorth, HjorthEpochLength, [], EEG.srate, size(EEG.data, 2));



%%


AllArtefacts = {ArtefactsHjorthUpSampled, SmoothWindows, ArtefactsMuscle, ArtefactsCorrelation, ArtefactsDifference, ArtefactsBig,  ArtefactsFlat, ArtefactsDisconnected};
ArtefactLabels = {'Hjorth', 'Padding', 'Muscle', 'Correlation', 'Difference', 'Big', 'Flat', 'Unplugged'};
sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, cd, 'test2', EndTime);

%%
AllArtefactsScoring = sprep.resample_artifacts(AllArtefacts, SampleRate, EpochLength, size(EEG.data, 2), numel(Scoring));
ArtefactsHjorthDownSampled =  sprep.resample_matrix(ArtefactsHjorthUpSampled, 1/EEG.srate, EpochLength, EEG.srate, size(EEG.data, 2), numel(Scoring));



%%
sprep.diagnose.improved_power(EpochPower, Frequencies, Scoring, ScoringLabels, ScoringIndexes, ...
    {ArtefactsHjorthDownSampled}, {'Hjorth'})
