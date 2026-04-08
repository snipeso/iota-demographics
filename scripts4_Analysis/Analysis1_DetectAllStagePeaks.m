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
Channels = Parameters.Channels;
ScoringLabels = Parameters.Labels.ScoringLabels;
Bands = Parameters.Bands;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;
HarmonicsRange = 1;

SourcePower =  fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheName = 'AllStagePeaks.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

% prepare metadata and blanks
Metadata = load_metadata(Paths.Metadata, Datasets);
Metadata = Metadata(Metadata.Session==1, :);


nRecordings = size(Metadata, 1);

AllPeriodicPeaks = table();
AllPeriodicPeaksWithHarmonics = table();

MatchHarmonics = Metadata;

MatchHarmonics = oscip.utils.setup_blank_columns(MatchHarmonics, {'Lower', 'Iota'}, ScoringLabels, {'Frequency', 'Amplitude'});

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels') % TODO: rerun everything with simplified artefact detection -.- (includes both sprep and oscip)

    if isempty(EpochPower);  continue;   end

    %%% clean up data
    MinEpochs = ceil(Parameters.MinStageMinutes/Parameters.EpochLengths.(Dataset));

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    % remove edge channels
    KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
    EpochPowerCore = mean(EpochPower(KeepChannels, :, :), 1, 'omitnan');

    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPowerCore, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    PeriodicStagePower = squeeze(PeriodicStagePower);

    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, HarmonicsRange);

    AllPeriodicPeaks = cat(1, AllPeriodicPeaks, AllPeaks);

    AllPeaks = oscip.detect.all_peaks(PeriodicStagePower, FrequenciesPeriodic, Metadata(RecordingIdx, :), ...
        MinPeakProminance, MinPeakDistance, []);

    AllPeriodicPeaksWithHarmonics = cat(1, AllPeriodicPeaksWithHarmonics, AllPeaks);

    % match harmonics
    for StageIdx = 1:numel(ScoringLabels)

        Peaks = AllPeaks(AllPeaks.Index == StageIdx, :);

        % get iota peak
        ColumnNames = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Iota');

        IotaPeak = sortrows(Peaks(Peaks.Frequency>= Bands.Iota(1) & Peaks.Frequency<=Bands.Iota(2), :), 'Amplitude', 'descend');
        if isempty(IotaPeak)
            continue
        end
        MatchHarmonics(RecordingIdx, ColumnNames) = IotaPeak(1, {'Frequency', 'Amplitude'});


        % get largest low-frequency peak
        ColumnNames = append([ScoringLabels{StageIdx}, '_'], {'Frequency', 'Amplitude'}, '_Lower');

        LowerPeak = sortrows(Peaks(Peaks.Frequency>=Bands.Iota(1)/3 & Peaks.Frequency<=Bands.Iota(2)/2, :), 'Amplitude', 'descend');

        if ~isempty(LowerPeak)
            MatchHarmonics(RecordingIdx, ColumnNames) = LowerPeak(1, {'Frequency', 'Amplitude'});
        else
            MatchHarmonics(RecordingIdx, ColumnNames) = {0, 0};
        end

    end

    disp(['Finished ', Filepath])
end

AllPeriodicPeaks.Stage = nan(size(AllPeriodicPeaks, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    AllPeriodicPeaks.Stage(AllPeriodicPeaks.Index==ScoringIdx) = ScoringIndexes(ScoringIdx);
end

AllPeriodicPeaksWithHarmonics.Stage = nan(size(AllPeriodicPeaksWithHarmonics, 1), 1);
for ScoringIdx = 1:numel(ScoringLabels)
    AllPeriodicPeaksWithHarmonics.Stage(AllPeriodicPeaksWithHarmonics.Index==ScoringIdx) = ScoringIndexes(ScoringIdx);
end

save(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'ScoringLabels', 'ScoringIndexes', 'MatchHarmonics', 'AllPeriodicPeaksWithHarmonics')
