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

EpochLength = 30; % TODO: make flexible depending on dataset

Stages = Parameters.Labels.ScoringLabels;

BandwidthRange = Parameters.FOOOF.peak_width_limits; % for fooof periodic peaks
MinTime = Parameters.MinTime; % at least 2 minutes of data

FittingFrequencyRange = Parameters.FOOOF.FrequencyRange;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;
MinCleanChannels = Parameters.MinChannels;

RangeSlopes = Parameters.FOOOF.RangeSlopes;
RangeIntercepts = Parameters.FOOOF.RangeIntercepts;

SourcePower =  fullfile(Paths.Processed, 'QuickOscip_thresholds');

CacheDir = Paths.Cache;
CacheName = 'PeriodicParameters_redux.mat';

% prepare metadata
Metadata = readtable(fullfile(Paths.Metadata));

OldSessions = Metadata.Session;
Metadata.Session = repmat({""}, size(Metadata, 1), 1);

for RowIdx = 1:size(Metadata, 1) % TODO, fix data table elsewhere
Name = Metadata.Participant{RowIdx};
    Metadata.Dataset{RowIdx} = Name(1:4);
    Metadata.Session{RowIdx} = ['Session', num2str(OldSessions(RowIdx))];
end



Metadata = Metadata(contains(Metadata.Dataset, Datasets), :);
% Metadata(~strcmp(Metadata.Condition, 'base')) = [];
Metadata = one_row_each(Metadata, 'Participant'); % ignores sessions (TODO: select only basleines)


%%% set up blanks
nRecordings = size(Metadata, 1);
nStages = numel(Stages);

PeriodicTopographies = nan(nRecordings, 122, nStages, nBands); % something goes wrong, 0s for some channels
AllPeriodicPeaks = table();

nOriginalColumns = size(Metadata, 2);

for RecordingIdx = 1:nRecordings

    Dataset = Metadata.Dataset{RecordingIdx};
    Participant = Metadata.Participant{RecordingIdx};
    Session = replace(Metadata.Session{RecordingIdx}, '_', '');

    Filepath = fullfile(SourcePower, Dataset, [Participant, '_', Dataset, '_', Session, '.mat']);

    if ~exist(Filepath, 'file')
        continue
    end

    % load in data
    load(Filepath, 'Chanlocs', 'PeriodicPower', 'FooofFrequencies', ...
        'Slopes', 'Intercepts', 'RSquared', 'Errors',...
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

    disp([num2str(RecordingIdx), '/', num2str(nRecordings)])
end


%%
save(fullfile(CacheDir, CacheName), 'Metadata', 'Chanlocs', 'PeriodicTopographies', ...
    'Bands', 'ScoringIndexes', 'ScoringLabels', 'AllPeriodicPeaks')

