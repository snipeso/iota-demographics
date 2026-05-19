
% TODO: change everything to take in data, get time courses, make a table
% with each row reflecting each REM bout, redo correlation between
% amplitude and bout, and also look at REM and time of night. Also take
% time to re-do transition plots to seperate iota and beta


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets.All;
Channels = Parameters.Channels;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);

ScoringLabels = Parameters.Labels.ScoringLabels;

BandwidthRange = Parameters.FOOOF.peak_width_limits; % for fooof periodic peaks
MinTime = Parameters.MinTime; % at least 2 minutes of data

FittingFrequencyRange = Parameters.FOOOF.FrequencyRange;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;
MinCleanChannels = Parameters.MinChannels;

MinStageData = 60*10; % 10 minutes

MeanSmoothSpan = 2;
MedianSmoothSpan = 2;

% parameters for identifying peak oscillation per band
Settings = oscip.default_settings();
Settings.PeakBandwidthMax = 20;
Settings.DistributionBandwidthMax = 20; % how much jitter there can be across periodic peaks

SourcePower =  fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheName = 'Timecourses.mat';

% prepare metadata
Metadata = readtable(fullfile(Paths.Metadata));
Metadata = Metadata(contains(Metadata.Dataset, Datasets), :);

%%% set up blanks
nRecordings = size(Metadata, 1);
nStages = numel(ScoringLabels);

AllPeriodicPeaks = table();

nOriginalColumns = 10; %size(Metadata, 2);

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, ScoringLabels, {'Exponent'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, ScoringLabels, {'Power', 'PeriodicPower', 'Peak'});

%%
for RecordingIdx = 1:nRecordings

    %%% load data
    Dataset = Metadata.Dataset{RecordingIdx};
    Participant = Metadata.Participant{RecordingIdx};
    Session = ['Session', num2str(Metadata.Session(RecordingIdx))];
    EpochLength = Parameters.EpochLengths.(Dataset);

    Filepath = fullfile(SourcePower, Dataset, [Participant, '_', Dataset, '_', Session, '.mat']);

    if ~exist(Filepath, 'file')
        continue
    end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic',  'Exponents', 'Chanlocs', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'EpochPower', 'Frequencies', 'Errors', 'Offsets', 'RSquared')

    MinEpochs = ceil(MinStageData/EpochLength);
    if isempty(PeriodicPower)
        continue
    end

    %%% remove artefacts and unneeded channels
    % artefacts based on fooof
    SpecparamArtefacts = specparam_artefact_detection( ...
        Exponents, Offsets,  Errors, RSquared, Parameters.FOOOF);

    try
    Artefacts = Artefacts | SpecparamArtefacts; % use both kinds
    catch
        Artefacts = SpecparamArtefacts;
    end

    RMChannels = labels2indexes([Channels.Edge, 129], Chanlocs);
    DataCells = polish_data({PeriodicPower, Exponents, EpochPower}, Artefacts, RMChannels);
    EpochPower = DataCells{3};
    PeriodicPower = DataCells{1};
    Exponents = DataCells{2};

    Table = detect_peaks_by_stage(EpochPower, Frequencies, Scoring, ...
        ScoringIndexes, MinEpochs, MedianSmoothSpan, MeanSmoothSpan, FittingFrequencyRange);

    MetaTable = repmat(Metadata(RecordingIdx, 1:nOriginalColumns), size(Table, 1), 1);
    Table = cat(2, MetaTable, Table);

    AllPeriodicPeaks = cat(1, AllPeriodicPeaks, Table);

    % tally per person
    PowerBands = squeeze(oscip.average_power_band_by_stage(permute(log(EpochPower), [3 1 2]), ...
        Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs));

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        fieldnames(Bands), ScoringLabels, PowerBands, 'Power');

    PeriodicPowerBands = squeeze(oscip.average_power_band_by_stage(permute(PeriodicPower, [3, 1, 2]), ...
        Scoring, ScoringIndexes, FrequenciesPeriodic, Bands, MinEpochs));

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        fieldnames(Bands), ScoringLabels, PeriodicPowerBands, 'PeriodicPower');

    ExponentsAveraged = oscip.utils.average_stages(Exponents, ...
        Scoring, ScoringIndexes, MinEpochs);

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        {''}, ScoringLabels, ExponentsAveraged, 'Exponent');

    PeaksMatrix = max_peak_per_stage_band(Table, Bands, ScoringIndexes);
Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
    BandLabels, ScoringLabels, PeaksMatrix, 'Peak');

    disp([num2str(RecordingIdx), '/', num2str(nRecordings)])
end



save(fullfile(CacheDir, CacheName), 'Metadata',  ...
    'Bands', 'ScoringIndexes', 'ScoringLabels', 'AllPeriodicPeaks')

