% Computes stage-average periodic power per recording (averaged across core
% channels), then detects all spectral peaks. Runs twice: once filtering out
% harmonics, once keeping them. Also extracts the dominant iota peak and the
% dominant lower-frequency peak per stage, to support harmonic matching
% downstream.
% Inputs:  Specparam mat files (EpochPower, Frequencies, Artefacts, Scoring, Chanlocs)
% Outputs: AllStagePeaks.mat (AllPeriodicPeaks, AllPeriodicPeaksWithHarmonics, MatchHarmonics)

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
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;
HarmonicsRange = Parameters.HarmonicsRange;

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheName = 'AllStagePeaks.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

Metadata = load_metadata(Paths.Metadata, Datasets);
nRecordings = size(Metadata, 1);

AllPeriodicPeaks = table();
AllPeriodicPeaksWithHarmonics = table();

MatchHarmonics = Metadata;
MatchHarmonics = oscip.utils.setup_blank_columns(MatchHarmonics, {'Lower', 'Iota'}, ScoringLabels, {'Frequency', 'Amplitude'});

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels')

    if isempty(EpochPower);  continue;   end

    %%% clean up data
    MinEpochs = ceil(Parameters.MinStageMinutes/Parameters.EpochLengths.(Dataset));

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower); % this handles the dips below 0 that can happen with smoothing and are incompatible with log space

    KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
    EpochPowerCore = mean(EpochPower(KeepChannels, :, :), 1, 'omitnan');

    %%% process data

    % periodic power
    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPowerCore, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    PeriodicStagePower = squeeze(PeriodicStagePower);

    % peaks
    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, HarmonicsRange);
    AllPeriodicPeaks = cat(1, AllPeriodicPeaks, AllPeaks);

    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, []);
    AllPeriodicPeaksWithHarmonics = cat(1, AllPeriodicPeaksWithHarmonics, AllPeaks);


    %%% extract dominant iota and lower-frequency peaks per stage for harmonic matching
    % CLAUDETODO: turn into a little function at bottom of script 
    %   MatchHarmonics(RecordingIdx, ColumnNames) = identify_harmonics()
    for StageIdx = 1:numel(ScoringLabels)

        Peaks = AllPeaks(AllPeaks.Index == StageIdx, :);

        % dominant iota peak
        ColumnNames = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Iota');
        IotaPeak = sortrows(Peaks(Peaks.Frequency >= Bands.Iota(1) & Peaks.Frequency <= Bands.Iota(2), :), 'Amplitude', 'descend');
        if isempty(IotaPeak)
            continue
        end
        MatchHarmonics(RecordingIdx, ColumnNames) = IotaPeak(1, {'Frequency', 'Amplitude'});

        % dominant lower-frequency peak (possible harmonic fundamental)
        ColumnNames = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Lower');
        LowerPeak = sortrows(Peaks(Peaks.Frequency >= Bands.Iota(1)/3 & Peaks.Frequency <= Bands.Iota(2)/2, :), 'Amplitude', 'descend');
        if ~isempty(LowerPeak)
            MatchHarmonics(RecordingIdx, ColumnNames) = LowerPeak(1, {'Frequency', 'Amplitude'});
        else
            MatchHarmonics(RecordingIdx, ColumnNames) = {0, 0};
        end
    end

    disp(['Finished ', Filepath])
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Label stages based on original indices

% TODOCLUADE suggested function at bttom of script: AllPeriodicPeaks = label_peak_stages(AllPeriodicPeaks, ScoringLabels, ScoringIndexes)
AllPeriodicPeaks.Stage = nan(size(AllPeriodicPeaks, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    AllPeriodicPeaks.Stage(AllPeriodicPeaks.Index == ScoringIdx) = ScoringIndexes(ScoringIdx);
end

AllPeriodicPeaksWithHarmonics.Stage = nan(size(AllPeriodicPeaksWithHarmonics, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    AllPeriodicPeaksWithHarmonics.Stage(AllPeriodicPeaksWithHarmonics.Index == ScoringIdx) = ScoringIndexes(ScoringIdx);
end

save(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'ScoringLabels', 'ScoringIndexes', 'MatchHarmonics', 'AllPeriodicPeaksWithHarmonics')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions