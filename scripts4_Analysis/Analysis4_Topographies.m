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

nRecordings = size(Metadata, 1);
nStages = numel(ScoringIndexes);
nBands = numel(BandLabels);

Metadata.Index = transpose(1:nRecordings);

PowerTopographies = nan(nRecordings, numel(Channels.EEG), nStages, nBands);
PeriodicTopographies = PowerTopographies;
CustomTopographies = PowerTopographies;

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'Chanlocs')

    if isempty(EpochPower) || isempty(PeriodicPower); continue; end

    % clean up data
    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    % select only channels to plot
    KeepChannels = labels2indexes(Channels.EEG, Chanlocs);
    EpochPower = EpochPower(KeepChannels, :, :);
    PeriodicPower = PeriodicPower(KeepChannels, :, :);
    Chanlocs = Chanlocs(KeepChannels);


    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/EpochLength);

    %%% get averages
    PowerTopographies(RecordingIdx, :, :, :) = ...
        oscip.average.power_band_by_stage(log10(EpochPower), Scoring, ScoringIndexes, ...
        Frequencies, Bands, MinEpochs);


    PeriodicTopographies(RecordingIdx, :, :, :) = ...
        oscip.average.power_band_by_stage(PeriodicPower, Scoring, ScoringIndexes, ...
        FrequenciesPeriodic, Bands, MinEpochs);

    CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);

    CustomTopographies(RecordingIdx, :, :, :) = ...
        oscip.average.power_band_by_custom_stage(PeriodicPower, Scoring, ScoringIndexes, ...
        FrequenciesPeriodic, CustomBands, MinEpochs);

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheName), 'Metadata', 'Bands', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'Chanlocs', ...
    'PowerTopographies', 'PeriodicTopographies', 'CustomTopographies')


