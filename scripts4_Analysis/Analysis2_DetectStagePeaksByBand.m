% For each recording, identifies one peak per traditional frequency band.
% Also saves total power, periodic power, and aperiodic parameters (exponent,
% offset) per band/stage. Produces an optional quick-look plot of the detected
% REM iota peak per recording for inspection.
% Inputs:  Specparam mat files (EpochPower, Frequencies, Artefacts, Scoring, Chanlocs, Exponents, Offsets)
% Outputs: AllStagePeaksByBand.mat (Metadata with peak/power columns, ScoringLabels, ScoringIndexes, Chanlocs)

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
nBands = numel(BandLabels);
ScoringLabels = Parameters.Labels.ScoringLabels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;
PlotProps = Parameters.PlotProps.Manuscript;

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheName = 'AllStagePeaksByBand.mat';

% % ICA sources alternative (uncomment both lines to switch):
% SourcePower = fullfile(Paths.Processed, 'ICASources');
% CacheName = 'AllStagePeaksByBand_ICA.mat';

toPlot = true;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

Metadata = load_metadata(Paths.Metadata, Datasets);
nRecordings = size(Metadata, 1);

 Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, ScoringLabels, {'Exponent', 'Offset'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, ScoringLabels, {'Power', 'PeriodicPower', 'Peak'});
Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, ...
    {'TST', 'SleepEfficiency', 'TIB', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', ...
     'TimeN3', 'PercN3', 'TimeREM', 'PercREM', 'SOL', 'REMLat', 'WASO'});
Metadata.Exists = false(nRecordings, 1);

Top10ChannelsREMBands = nan(nRecordings, nBands, 10);


nFrequencies = 173; % I just know
nStages = numel(ScoringIndexes);
AllPeriodicSpectra = nan(nRecordings, numel(Channels.coreEEG), nStages, nFrequencies);
AllPeriodicPeaks =  nan(nRecordings, nStages, nBands, 6); % TODO: rerun and analyze globality
FrequenciesPeriodic = [];

for RecordingIdx = 1:nRecordings

    %%% load in data
    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Exponents', 'Offsets')

    if isempty(EpochPower);  continue;   end

    EpochLength = Parameters.EpochLengths.(Dataset);

    %%% overall night metrics
    HypnogramSummary = sprep.scoring.standard_hypnogram_parameters(Scoring, EpochLength);
    Variables = fieldnames(HypnogramSummary);
    for Variable = Variables'
        Metadata.(Variable{1})(RecordingIdx) = HypnogramSummary.(Variable{1});
    end

    %%% exclude recording if not enough clean REM sleep
    if nnz(Scoring(~all(Artefacts, 1))==1)*EpochLength/60 < Parameters.MinStageMinutes
        warning('not enough rem')
        continue
    end

    %%% clean up data
    MinEpochs = ceil(Parameters.MinStageMinutes*60/Parameters.EpochLengths.(Dataset));

    [EpochPower, Exponents, Offsets, Chanlocs] = remove_recording_artefacts(EpochPower, Exponents, Offsets, Artefacts, Channels.coreEEG, Chanlocs);

    %%% get averages and save to Metadata

    % log-power
    PowerBands = squeeze(oscip.average.power_band_by_stage(mean(log(EpochPower), 1, 'omitnan'), ...
        Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs));
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PowerBands, 'Power');

    % periodic power
    % NB: recalculating periodic power here (rather than loading from file) because
    % this is more sensitive to peak frequencies, which is used later for peak detection
    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPower, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    if  all(isnan(PeriodicStagePower(:, 5, :)), 'all')
        warning('no REM spectra')
        continue
    end

    AllPeriodicSpectra(RecordingIdx, :, :, :) = PeriodicStagePower;

    PeriodicPowerBands = squeeze(mean(oscip.average.power_bands(PeriodicStagePower, Bands, FrequenciesPeriodic), 1, 'omitnan'));
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PeriodicPowerBands, 'PeriodicPower');

    % aperiodic parameters per stage (mean across channels, then stage average)
    ExponentByStage = squeeze(oscip.average.stages(mean(Exponents, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
    OffsetByStage   = squeeze(oscip.average.stages(mean(Offsets,   1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), {''}, ScoringLabels, ExponentByStage, 'Exponent');
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), {''}, ScoringLabels, OffsetByStage, 'Offset');

    % periodic peaks
    PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FrequenciesPeriodic, Bands);
    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PeaksByStageByBand, 'Peak');

    AllPeriodicPeaks(RecordingIdx, :, :, :) = PeaksByStageByBand;

    %%% max channels per band
    Top10ChannelsREMBands(RecordingIdx, :, :) = top_channels_per_band(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, BandLabels, Chanlocs);

    %%% quality check plot
    if toPlot
        close all

        Filename = extractBetween(Filepath, [Dataset, '\'], '.mat');
        plot_iota_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, Metadata, RecordingIdx, Chanlocs, BandLabels, ScoringIndexes, PlotProps)
        chART.save_figure([Filename{1}, '_REMpeak.png'], fullfile(SourcePower, Dataset), PlotProps)
    end

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', Filepath])
end


save(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs', 'Top10ChannelsREMBands', 'AllPeriodicPeaks', 'AllPeriodicSpectra', 'FrequenciesPeriodic')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function Top10Channels = top_channels_per_band(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, BandLabels, Chanlocs)
% For each band, finds the 10 channels with highest periodic power at the
% REM peak frequency and returns their numeric channel labels.

REMIdx = 5;
nBands = numel(BandLabels);
Top10Channels = nan(nBands, 10);
for BandIdx = 1:nBands

    PeakFrequency =  dsearchn(FrequenciesPeriodic', PeaksByStageByBand(REMIdx, BandIdx, 1));
    if ~isnan(PeakFrequency)
        [~, Top10Indexes] = maxk(PeriodicStagePower(:, REMIdx,PeakFrequency), 10);
        Top10Channels(BandIdx, :) = indexes2labels(Top10Indexes, Chanlocs);
    end
end
end


function [EpochPower, Exponents, Offsets, Chanlocs] = remove_recording_artefacts(EpochPower, Exponents, Offsets, Artefacts, CoreChannels, Chanlocs)

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
Exponents  = sprep.remove_artefacts(Exponents, Artefacts);
Offsets    = sprep.remove_artefacts(Offsets, Artefacts);

KeepChannels = labels2indexes(CoreChannels, Chanlocs);
EpochPower = EpochPower(KeepChannels, :, :);
Exponents  = Exponents(KeepChannels, :);
Offsets    = Offsets(KeepChannels, :);
Chanlocs   = Chanlocs(KeepChannels);
end


function plot_iota_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, Metadata, RecordingIdx, Chanlocs, BandLabels, ScoringIndexes, PlotProps)

PlotProps.Figure.Padding = 10;
PlotProps.Axes.xPadding = 1;
Amp  = Metadata.R_PeakAmplitude_Iota(RecordingIdx);
BW   = Metadata.R_PeakBandwidth_Iota(RecordingIdx);
REMPeak = Metadata.R_PeakFrequency_Iota(RecordingIdx);
N3Peak  = Metadata.N3_PeakFrequency_Iota(RecordingIdx);
Title = [Metadata.Participant{RecordingIdx}, ' S', num2str(Metadata.Session(RecordingIdx))];

figure('Units','centimeters','Position',[0 0 17 6])

chART.sub_plot([], [1 4], [1 1], [], true, '', PlotProps);
oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==1, strcmp(BandLabels, 'Iota'))
title([Title, ' REM iota peak (', num2str(round(Amp, 2)), '+-', num2str(round(BW, 1)), ' miV)'])

chART.sub_plot([], [1 4], [1 2], [], true, '', PlotProps);
chART.plot.eeglab_topoplot(squeeze(PeriodicStagePower(:, 5, dsearchn(FrequenciesPeriodic', REMPeak))), Chanlocs, [], [], [], 'Linear', PlotProps);

chART.sub_plot([], [1 4], [1 3], [], true, '', PlotProps);
oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==-3, strcmp(BandLabels, 'Iota'))
title('N3')

chART.sub_plot([], [1 4], [1 4], [], true, '', PlotProps);
chART.plot.eeglab_topoplot(squeeze(PeriodicStagePower(:, 1, dsearchn(FrequenciesPeriodic', N3Peak))), Chanlocs, [], [], [], 'Linear', PlotProps);
end
