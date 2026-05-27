% This script creates the master metadata file used by the analysis scripts
% to gather the relevant data. It also calculates the sleep staging
% information.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;
SourcePower = Paths.SourcePower;

ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

CacheDir = Paths.Cache;
CacheName = 'Metadata.mat';

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

Metadata = load_metadata(Paths.Metadata, Datasets);
nRecordings = size(Metadata, 1);

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'TST', 'SleepEfficiency', 'TIB', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', ...
    'TimeN3', 'PercN3', 'TimeREM', 'PercREM', 'SOL', 'REMLat', 'WASO'});
Metadata.Exists = false(nRecordings, 1);


for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'PeriodicPower', 'Frequencies', 'Artefacts', 'Scoring', 'EpochLength')

    if isempty(PeriodicPower);  continue;   end

    %%% overall night metrics
    HypnogramSummary = sprep.scoring.standard_hypnogram_parameters(Scoring, EpochLength);
    for Variable = fieldnames(HypnogramSummary)'
        Metadata.(Variable{1})(RecordingIdx) = HypnogramSummary.(Variable{1});
    end

    %%% exclude recording if not enough clean REM sleep
    PeriodicPower = squeeze(mean(sprep.remove_artefacts(PeriodicPower, Artefacts), 1, 'omitnan'));
    REMPower = PeriodicPower(Scoring==1, 1);
    nCleanEpochs = nnz(~isnan(REMPower));

    MinEpochs = ceil(Parameters.MinStageMinutes*60/EpochLength);

    if nCleanEpochs < MinEpochs
        warning('not enough rem')
        continue
    end

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', Filepath])
end

save(fullfile(CacheDir, CacheName), 'Metadata')
