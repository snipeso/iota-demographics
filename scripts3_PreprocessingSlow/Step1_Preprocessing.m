% This script takes the participants with highest amplitude iota, and
% carefully cleans NREM and REM data for source localization

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Lab = 'KISPI';
% Lab = 'NIN';
Refresh = false;

Parameters = icaPrepParameters(Lab);
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
ChannelsToKeep = Channels.SourceLocChannels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

WelchWindowLength = Parameters.Welch.WindowLength;
WelchOverlap = Parameters.Welch.Overlap;

FrequencyRange = Parameters.FOOOF.FrequencyRange; % frequencies over which to fit the model
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

% plot parameters
ScatterPlotDotSize = 5; % dots are sized based on periodic peak amplitude, but this scales the whole range
ScatterPlotDotTransparency = .2;
xLog = false;
yLog = false;

CacheDir = Paths.Cache;
CacheName = 'PeriodicParameters_redux.mat';
CacheDestinationName = 'ICA_Metadata.mat';

SourceEEG = Paths.UncleanEEG;
SourceQuickPower = Paths.QuickProcessed;

DestinationEEG = Paths.ICAProcessed;

MinTimeWindow = 5; % minimum continuous minutes of stage to consider
MinTimeEpochs = MinTimeWindow*60/EpochLength;

MaxTimeWindow = 20;
MaxTimeEpochs = MaxTimeWindow*60/EpochLength;

MaxChannelsToInterpolate = 10;
LineNoise = Parameters.LineNoise;

HighPassFilter = 2;

Bands = struct();
Bands.Sigma = Parameters.Bands.Sigma;
Bands.Iota = Parameters.Bands.Iota;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

% identify top participants, and work my way down that list
load(fullfile(CacheDir, CacheName), 'Metadata')

Metadata(Metadata.Age<15 | Metadata.Age>30, :) = [];
Metadata(isnan(Metadata.R_PeakFrequency_Iota), :) = [];
Metadata = sortrows(Metadata, 'R_PeakAmplitude_Iota');

nParticipants = size(Metadata, 1);
Blank = nan(nParticipants, 1);
Metadata.InterpolatedArtefacts = Blank;
Metadata.minNREM = Blank;
Metadata.minREM = Blank;


for FileIdx = 1:nParticipants


    Filename = [Metadata.Participant{FileIdx}, '_', Metadata.Dataset{FileIdx}, ...
        '_', replace(Metadata.Session{FileIdx}, '_', ''), '.mat'];
    DestinationPath = fullfile(DestinationEEG, Metadata.Dataset{FileIdx}, Filename);

    if ~Refresh && exist(DestinationPath, 'file')
        disp(['Already did ', Filename])
        continue
    end

    % load in power & scoring
    load(fullfile(SourceQuickPower, Metadata.Dataset{FileIdx},  Filename), 'PeriodicPower', 'FooofFrequencies', 'Scoring', 'Chanlocs') % TODO, might change to FrequenciesPeriodic?
    Frequencies = FooofFrequencies;
    CzIdx = labels2indexes('Cz', Chanlocs);
    PeriodicPower(CzIdx, :) = []; % remove cz (its only a blank)
    Chanlocs(CzIdx) = [];

    % load in raw EEG
    load(fullfile(SourceEEG, Metadata.Dataset{FileIdx}, Filename), 'EEG')
    EEG = pop_select(EEG, 'nochannel', CzIdx);

    % select only NREM2 and REM
    REMScores = select_bouts_by_length(Scoring == 1, MinTimeEpochs);
    NREMScores = select_bouts_by_length(Scoring == -2, MinTimeEpochs);
    Scoring = Scoring(REMScores | NREMScores);
    PeriodicPower = PeriodicPower(:, REMScores | NREMScores, :);
    EEG = sprep.eeg.cut_out_artefacts(EEG, not(REMScores | NREMScores), EpochLength);

    % detect artefacts
    Artefacts = detect_all_artefacts(EEG, Parameters.LineNoise, EpochLength);
    Artefacts(:, sum(Artefacts, 1)>MaxChannelsToInterpolate) = true;

    % select best minutes of NREM and REM
    BandData = oscip.utils.average_bands(PeriodicPower(...
        labels2indexes(Parameters.Channels.CoreEEG, Chanlocs), :, :), Bands, Frequencies);
    Sigma = smooth(transpose(squeeze(mean(BandData(:, :, 1), 1, 'omitnan'))), 10);
    Iota = smooth(transpose(squeeze(mean(BandData(:, :, 2), 1, 'omitnan'))), 10);

    NREMEpochs = select_best_data(Scoring==-2, Artefacts, MaxTimeEpochs, Sigma);
    REMEpochs = select_best_data(Scoring==1, Artefacts, MaxTimeEpochs, Iota);

    % run ICA
    [NREMEEG, InterpNREM] = ica_on_subset(EEG, NREMEpochs, EpochLength, Artefacts, ...
        LineNoise, MaxChannelsToInterpolate, ChannelsToKeep);
    [REMEEG, InterpREM] = ica_on_subset(EEG, REMEpochs, EpochLength, Artefacts, ...
        LineNoise, MaxChannelsToInterpolate, ChannelsToKeep);

    % save
    save(DestinationPath, 'NREMEEG', 'REMEEG')
    Metadata.minNREM = (size(NREMEEG.data, 2)/EEG.srate)/60;
    Metadata.minREM = (size(REMEEG.data, 2)/EEG.srate)/60;

    Metadata.InterpolatedArtefactsNREM = nnz(InterpNREM==1)/nnz(InterpNREM==0);
    Metadata.InterpolatedArtefactsREM = nnz(InterpREM==1)/nnz(InterpREM==0);
end

save(fullfile(CacheDir, CacheDestinationName), 'Metadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function [EEG, InterpolatedArtefacts] = ica_on_subset(EEG, KeepEpochs, EpochLength, Artefacts, LineNoise, MaxChannelsToInterpolate, ChannelsToKeep)

HighPassFilter = 2;
Stopband = 1;
ArtefactTypes = {'Eye', 'Heart', 'Muscle'};

% get subset
EEG = sprep.eeg.cut_out_artefacts(EEG, ~KeepEpochs, EpochLength);
Artefacts = Artefacts(:, KeepEpochs);

% process
EEG = sprep.line_filter(EEG, LineNoise, false); % this is done early, because it will be needed also for the ICA % SUPER IMPORTANT< EEG DATA NEEDS TO BE FILTERED

% interpolate
[EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate);

% restore Cz and average reference
EEG = add_cz(EEG);
EEG = eeg_checkset(EEG);

% run ICA
EEGFiltered = sprep.highpass_eeg(EEG, HighPassFilter, Stopband);
EEGICA = sprep.eeglab_ica(EEGFiltered);

% switch out clean filtered data for all epochs unfiltered data
EEGICA.data = EEG.data;
EEGICA = eeg_checkset(EEGICA);

% remove bad ICA artefacts
EEG = sprep.eeg.remove_ica_artefacts(EEGICA, ArtefactTypes);

% remove channels Elena doesn't include in model
EEG = pop_select(EEG, 'channel', labels2indexes(ChannelsToKeep, EEG.chanlocs));
end



function BestEpochs = select_best_data(Scores, Artefacts, MaxEpochs, BandData)
% Scores is boolean for stage of interest

% don't consider epochs where there's too many artefacts (before, the code sets all artefacts to 1 if they go above threshold)
Scores(all(Artefacts, 1)) = 0;

% look only at epochs of relevant stage
nArtefacts = sum(Artefacts, 1);
nArtefacts(~Scores) = nan;

% select from data with 50% highest amplitude
if nnz(Scores) > 2*MaxEpochs % only if there's enough data
    BandThreshold = median(BandData);
    nArtefacts(BandData<BandThreshold) = nan;
end

% get the n cleanest epochs
[~, CleanestEpochs] = mink(nArtefacts, ceil(MaxEpochs));
BestEpochs = false(size(Scores));
BestEpochs(CleanestEpochs) = true;
end



