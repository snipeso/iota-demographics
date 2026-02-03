% This script gets the stage spectra of each individual, smooths the signal
% a bit, and then finds all the peaks possible. It's to look at the
% distribution of spectra without assuming traditional boundaries of
% frequency bands. Can be a bit messy for analyses though, so it's more for
% a sanity check.



clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters


Parameters = analysisParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;

AllChannels = Parameters.Channels.CoreEEG;
ScoringLabels = Parameters.Labels.ScoringLabels;

FittingFrequencyRange = Parameters.FOOOF.FrequencyRange;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;
MinStageMinutes = Parameters.MinStageMinutes;

SourcePower =  fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheName = 'AllStagePeaks.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%

% prepare metadata
Metadata = load_metadata(Paths.Metadata, Datasets);


