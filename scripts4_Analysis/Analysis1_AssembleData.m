% runs fooof on all sleep recordings split by stage, and gets basic numbers that allow
% comparisons. updates metadata table, and creates big table of all
% detected peaks.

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

EpochLength = 20; % TODO: make flexible depending on dataset

ScoringLabels = Parameters.Labels.ScoringLabels;

BandwidthRange = Parameters.FOOOF.peak_width_limits; % for fooof periodic peaks
MinTime = Parameters.MinTime; % at least 2 minutes of data

FittingFrequencyRange = Parameters.FOOOF.FrequencyRange;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;
MinCleanChannels = Parameters.MinChannels;

RangeSlopes = Parameters.FOOOF.RangeSlopes;
RangeIntercepts = Parameters.FOOOF.RangeIntercepts;

% parameters for identifying peak oscillation per band
Settings = oscip.default_settings();
Settings.PeakBandwidthMax = 20;
Settings.DistributionBandwidthMax = 20; % how much jitter there can be across periodic peaks

SourcePower =  fullfile(Paths.Processed, 'QuickOscip_thresholds');

CacheDir = Paths.Cache;
CacheName = 'PeriodicParameters_redux.mat';

% prepare metadata
Metadata = readtable(fullfile(Paths.Metadata));


% TODO TEMP: fix nin table
% OldSessions = Metadata.Session;
% Metadata.Session = repmat({""}, size(Metadata, 1), 1);
% 
% for RowIdx = 1:size(Metadata, 1) % TODO, fix data table elsewhere
%     Name = Metadata.Participant{RowIdx};
%     Metadata.Dataset{RowIdx} = Name(1:4);
%     Metadata.Session{RowIdx} = ['Session', num2str(OldSessions(RowIdx))];
% end
% 


Metadata = Metadata(contains(Metadata.Dataset, Datasets), :);
% Metadata(~strcmp(Metadata.Condition, 'base')) = [];
Metadata = one_row_each(Metadata, 'Participant'); % ignores sessions (TODO: select only basleines)


%%% set up blanks
nRecordings = size(Metadata, 1);
nStages = numel(ScoringLabels);

PeriodicTopographies = nan(nRecordings, 122, nStages, nBands); % something goes wrong, 0s for some channels
AllPeriodicPeaks = table();

nOriginalColumns = size(Metadata, 2);

Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, ScoringLabels);


for RecordingIdx = 1:100 %nRecordings

    Dataset = Metadata.Dataset{RecordingIdx};
    Participant = Metadata.Participant{RecordingIdx};
    Session = replace(Metadata.Session{RecordingIdx}, '_', '');
    EpochLength = Parameters.EpochLengths.(Dataset);

    Filepath = fullfile(SourcePower, Dataset, [Participant, '_', Dataset, '_', Session, '.mat']);

    if ~exist(Filepath, 'file')
        continue
    end

    % load in data
    load(Filepath, 'Chanlocs', 'PeriodicPower', 'FooofFrequencies', ...
        'Slopes', 'Intercepts', 'RSquared', 'Errors', 'PeriodicPeaks', ...
        'Scoring', 'ScoringIndexes', 'ScoringLabels')

    % TODO: load in artefacts from somewhere else?

    CzIdx = find(strcmpi({Chanlocs.labels}, 'CZ'));
    Chanlocs(CzIdx) = [];
    PeriodicPower(CzIdx, :, :) = [];
    Slopes(CzIdx, :) = [];
    Intercepts(CzIdx, :) = [];
    RSquared(CzIdx, :) = [];
    Errors(CzIdx, :) = [];

    % exclude epochs/channels outside of physiological ranges
    PeriodicPower = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors, ...
        RangeSlopes, RangeIntercepts, MinRSquared, MaxError, []);


    % recalculate peaks by each stage
    MainEEGChannels = labels2indexes(Channels.MainEEG, Chanlocs);

    MinEpochs = ceil(MinTime/EpochLength);
    Table = oscip.periodic_peaks_by_stage(squeeze(mean(PeriodicPower(MainEEGChannels, :, :), 1, 'omitnan')), ...
        FooofFrequencies, Scoring, ScoringIndexes, Metadata(RecordingIdx, 1:nOriginalColumns), MinEpochs);

    AllPeriodicPeaks = cat(1, AllPeriodicPeaks, Table);

    % standard topographies
    PeriodicTopographies(RecordingIdx, :, :, :) = oscip.average_power_band_by_stage(PeriodicPower, ...
        Scoring, ScoringIndexes, FooofFrequencies, Bands, MinEpochs);

    % tally per person
    PeriodicPeaksByStage = oscip.peak_by_stage_by_band(PeriodicPeaks, Bands, Scoring, ScoringIndexes, Settings); % OLD
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), BandLabels, ScoringLabels, PeriodicPeaksByStage, ...
        'Peak');

    BandStageData = squeeze(mean(oscip.average_power_band_by_stage(PeriodicPower, ...
        Scoring, ScoringIndexes, FooofFrequencies, Bands, MinEpochs), 1, 'omitnan'));
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), BandLabels, ScoringLabels, BandStageData, ...
        'PeriodicPower');

    SlopesStages = squeeze(mean(oscip.utils.average_stages(Slopes, Scoring, ScoringIndexes, MinEpochs), 1, 'omitnan'));
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), BandLabels, ScoringLabels, SlopesStages, ...
        'Slope');

    disp([num2str(RecordingIdx), '/', num2str(nRecordings)])
end



save(fullfile(CacheDir, CacheName), 'Metadata', 'Chanlocs', 'PeriodicTopographies', ...
    'Bands', 'ScoringIndexes', 'ScoringLabels', 'AllPeriodicPeaks')

