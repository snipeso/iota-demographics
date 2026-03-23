% get Topographies whcih are Recording x Channel x Stage x Band, for power,
% periodic power, and custom power bands. Custom bands based on Metadata
% (see Analysis2/3) for each stage/band. Save chanlocs. Be sure to remove
% artefacts first (again, see other scripts in this folder)


clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;
Channels = Parameters.Channels;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

SourcePower = fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheName = 'Topographies.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata')

Metadata = fix_nin_sessions(Metadata);
Metadata = assign_unique_session(Metadata);

nRecordings = size(Metadata, 1);
nStages = numel(ScoringIndexes);
nBands = numel(BandLabels);

PowerTopographies = [];
PeriodicTopographies = [];
CustomTopographies = [];
Chanlocs = [];

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'Chanlocs')

    if isempty(EpochPower) || isempty(PeriodicPower)
        continue
    end

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/EpochLength);

    for StageIdx = 1:nStages
        Scores = Scoring == ScoringIndexes(StageIdx);
        if nnz(Scores) < MinEpochs
            continue
        end

        for BandIdx = 1:nBands
            StandardRange = Bands.(BandLabels{BandIdx});

            PowerTopographies(RecordingIdx, :, StageIdx, BandIdx) = average_band_topography( ...
                EpochPower, Frequencies, Scores, StandardRange, true);

            PeriodicTopographies(RecordingIdx, :, StageIdx, BandIdx) = average_band_topography( ...
                PeriodicPower, FrequenciesPeriodic, Scores, StandardRange, false);

            CustomRange = get_custom_range(Metadata, RecordingIdx, ScoringLabels{StageIdx}, BandLabels{BandIdx}, StandardRange);
            CustomTopographies(RecordingIdx, :, StageIdx, BandIdx) = average_band_topography( ...
                PeriodicPower, FrequenciesPeriodic, Scores, CustomRange, false);
        end
    end

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheName), 'Metadata', 'Bands', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'Chanlocs', ...
    'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')


function Topography = average_band_topography(Power, Frequencies, Scores, Range, UseLogPower)

RangeIdx = dsearchn(Frequencies', Range(:));
RangeIdx = sort(RangeIdx);

Data = Power(:, Scores, RangeIdx(1):RangeIdx(2));

if UseLogPower
    Data = log10(Data);
end

Topography = squeeze(mean(mean(Data, 3, 'omitnan'), 2, 'omitnan'));
Topography = reshape(Topography, 1, []);
end


function Range = get_custom_range(Metadata, RecordingIdx, StageLabel, BandLabel, FallbackRange)

FrequencyColumn = [StageLabel, '_PeakFrequency_', BandLabel];
BandwidthColumn = [StageLabel, '_PeakBandwidth_', BandLabel];

Frequency = Metadata.(FrequencyColumn)(RecordingIdx);
Bandwidth = Metadata.(BandwidthColumn)(RecordingIdx);

if isnan(Frequency) || isnan(Bandwidth) || Bandwidth<=0
    Range = FallbackRange;
else
    Range = sort(Frequency + [-Bandwidth, Bandwidth]);
end
end
