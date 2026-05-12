% Computes per-channel average power topographies for all recordings,
% stages, and bands: total power (log), periodic power, and custom-band
% periodic power (using each recording's individual peak frequency from
% Analysis2). Output array is Recording x Channel x Stage x Band.
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat (for custom bands)
% Outputs: Topographies.mat (PowerTopographies, PeriodicTopographies, CustomTopographies, + metadata)
% Note to self: this is a sperate script from Analysis2 because it uses all
% the channels.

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

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheName = 'Topographies.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata')

Metadata = adjust_metadata(Metadata, true, 'Sessions');

nRecordings = size(Metadata, 1);
nStages = numel(ScoringIndexes);
nBands = numel(BandLabels);

PowerTopographies = nan(nRecordings, numel(Channels.EEG), nStages, nBands);
PeriodicTopographies = PowerTopographies;
CustomTopographies = PowerTopographies;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'Chanlocs')

    if isempty(EpochPower) || isempty(PeriodicPower); continue; end

    %%% clean up data
    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    KeepChannels = labels2indexes(Channels.EEG, Chanlocs);
    EpochPower = EpochPower(KeepChannels, :, :);
    PeriodicPower = PeriodicPower(KeepChannels, :, :);
    Chanlocs = Chanlocs(KeepChannels);

    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes*60/EpochLength);

    %%% average topographies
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
