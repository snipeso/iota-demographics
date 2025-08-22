% This script takes the participants with highest amplitude iota, 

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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

% identify top participants, and work my way down that list
load(fullfile(CacheDir, CacheName), 'Metadata')

Metadata(Metadata.Age<15 | Metadata.Age>30, :) = [];
Metadata(isnan(Metadata.R_PeakFrequency_Iota), :) = [];
Metadata = sortrows(Metadata, 'R_PeakAmplitude_Iota');

nParticipants = size(Metadata, 1);


for FileIdx = 1:nParticipants
    
    
    Filename = [Metadata.Participant{FileIdx}, '_', Metadata.Dataset{FileIdx}, ...
        '_', replace(Metadata.Session{FileIdx}, '_', ''), '.mat'];
    DestinationPath = fullfile(DestinationEEG, Metadata.Dataset{FileIdx}, Filename);

    if ~Refresh && exist(DestinationPath, 'file')
        disp(['Already did ', Filename])
        continue
    end

    % load in power & scoring
    load(fullfile(SourceQuickPower, Metadata.Dataset{FileIdx},  Filename), 'PeriodicPower', 'FooofFrequencies', 'Scoring') % TODO, might change to FrequenciesPeriodic?

    % load in raw EEG
    load(fullfile(SourceEEG, Metadata.Dataset{FileIdx}, Filename), 'EEG')

    A=1;

end

save(fullfile(CacheDir, CacheDestinationName), 'Metadata')




