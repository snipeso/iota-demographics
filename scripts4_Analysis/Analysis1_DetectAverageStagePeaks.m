% Computes stage-average periodic power per recording (averaged across core
% channels), then detects all spectral peaks. Runs twice: once filtering out
% harmonics, once keeping them. Also extracts the dominant iota peak and the
% dominant lower-frequency peak per stage, to support harmonic matching
% downstream.
% Inputs:  Specparam mat files (EpochPower, Frequencies, Artefacts, Scoring, Chanlocs)
% Outputs: AverageStagePeaks.mat (AllPeriodicPeaks, AllPeriodicPeaksWithHarmonics, MatchHarmonics)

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
CacheName = 'AverageStagePeaks.mat';
 

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

Metadata = load_metadata(Paths.Metadata, Datasets);
nRecordings = size(Metadata, 1);
Metadata.RecordingIndex = transpose(1:nRecordings);

AllPeriodicPeaks = table();
AllPeriodicPeaksWithHarmonics = table();

MatchHarmonics = Metadata;
MatchHarmonics = oscip.utils.setup_blank_columns(MatchHarmonics, {'Lower', 'Iota'}, ScoringLabels, {'Frequency', 'Amplitude'});
MatchHarmonics = oscip.utils.setup_blank_columns(MatchHarmonics, {''}, {''}, ...
    {'TST', 'SleepEfficiency', 'TIB', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', ...
     'TimeN3', 'PercN3', 'TimeREM', 'PercREM', 'SOL', 'REMLat', 'WASO'});
MatchHarmonics.Exists = false(nRecordings, 1);

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels')

    if isempty(EpochPower);  continue;   end

    EpochLength = Parameters.EpochLengths.(Dataset);

    %%% overall night metrics
    HypnogramSummary = sprep.scoring.standard_hypnogram_parameters(Scoring, EpochLength);
    for Variable = fieldnames(HypnogramSummary)'
        MatchHarmonics.(Variable{1})(RecordingIdx) = HypnogramSummary.(Variable{1});
    end

    %%% exclude recording if not enough clean REM sleep
    if nnz(Scoring(~all(Artefacts, 1))==1)*EpochLength/60 < Parameters.MinStageMinutes
        warning('not enough rem')
        continue
    end

    %%% clean up data
    MinEpochs = ceil(Parameters.MinStageMinutes*60/EpochLength);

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

    if all(isnan(PeriodicStagePower(5, :)), 'all')
        warning('no REM spectra')
        continue
    end

    % peaks
    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, HarmonicsRange);
    AllPeriodicPeaks = cat(1, AllPeriodicPeaks, AllPeaks);

    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, []);
    AllPeriodicPeaksWithHarmonics = cat(1, AllPeriodicPeaksWithHarmonics, AllPeaks);


    % extract dominant iota and lower-frequency peaks per stage for harmonic matching
    MatchHarmonics(RecordingIdx, :) = identify_harmonics(AllPeaks, ScoringLabels, Bands, MatchHarmonics(RecordingIdx, :));

    MatchHarmonics.Exists(RecordingIdx) = true;
    disp(['Finished ', Filepath])
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Label stages based on original indices

AllPeriodicPeaks = relabel_peak_stages(AllPeriodicPeaks, ScoringLabels, ScoringIndexes);
AllPeriodicPeaksWithHarmonics = relabel_peak_stages(AllPeriodicPeaksWithHarmonics, ScoringLabels, ScoringIndexes);

save(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'ScoringLabels', 'ScoringIndexes', 'MatchHarmonics', 'AllPeriodicPeaksWithHarmonics')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function Row = identify_harmonics(AllPeaks, ScoringLabels, Bands, Row)
% For each stage, finds the dominant iota peak and dominant lower-frequency
% peak (potential harmonic fundamental) and fills the corresponding columns.

for StageIdx = 1:numel(ScoringLabels)
    Peaks = AllPeaks(AllPeaks.Index == StageIdx, :);

    IotaColumns = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Iota');
    IotaPeak = sortrows(Peaks(Peaks.Frequency >= Bands.Iota(1) & Peaks.Frequency <= Bands.Iota(2), :), 'Amplitude', 'descend');
    if isempty(IotaPeak)
        continue
    end
    Row(1, IotaColumns) = IotaPeak(1, {'Frequency', 'Amplitude'});

    LowerColumns = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Lower');
    LowerPeak = sortrows(Peaks(Peaks.Frequency >= Bands.Iota(1)/3 & Peaks.Frequency <= Bands.Iota(2)/2, :), 'Amplitude', 'descend');
    if ~isempty(LowerPeak)
        Row(1, LowerColumns) = LowerPeak(1, {'Frequency', 'Amplitude'});
    else
        Row(1, LowerColumns) = {0, 0};
    end
end
end


function PeakTable = relabel_peak_stages(PeakTable, ScoringLabels, ScoringIndexes)
% Converts the integer Index column to the numeric scoring code used in Scoring arrays.

PeakTable.Stage = nan(size(PeakTable, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    PeakTable.Stage(PeakTable.Index == ScoringIdx) = ScoringIndexes(ScoringIdx);
end
end