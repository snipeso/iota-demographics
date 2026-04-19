% This code, unlike the previous one, identifies one peak per traditional
% band. It maximizes sensitivity, but then only picks one peak per band.
% It's great for flexible analyses and will be the template applied to
% other datasets.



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

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;

% SourcePower =  fullfile(Paths.Processed, 'Specparam');
% CacheDir = Paths.Cache;
% CacheName = 'AllStagePeaksByBand.mat';

SourcePower =  fullfile(Paths.Processed, 'ICASources');
CacheDir = Paths.Cache;
CacheName = 'AllStagePeaksByBand_ICA.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

% prepare metadata and blanks
Metadata = load_metadata(Paths.Metadata, Datasets);

 Metadata(~contains(Metadata.Participant, {'119', '135', '146'}), :) = []; % TEMP

nRecordings = size(Metadata, 1);
% TODO exponents and offsets
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, ScoringLabels, {'Power', 'PeriodicPower', 'Peak'});
Metadata.Exists = false(nRecordings, 1);

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels') % TODO: rerun everything with simplified artefact detection -.- (includes both sprep and oscip)

    if isempty(EpochPower);  continue;   end

    %%% clean up data
    MinEpochs = ceil(Parameters.MinStageMinutes/Parameters.EpochLengths.(Dataset));

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    % % remove edge channels
    % KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
    % EpochPowerCore = EpochPower(KeepChannels, :, :);
    % Chanlocs = Chanlocs(KeepChannels);
    EpochPowerCore = EpochPower;

    % save epoch power per band
    PowerBands = squeeze(oscip.average.power_band_by_stage(mean(log(EpochPower), 1, 'omitnan'), ...
        Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs));

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PowerBands, 'Power');

    % compute periodic power for all channels and all stages
    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPowerCore, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    % save periodic power
    PowerBands = squeeze(mean(oscip.average.power_bands(PeriodicStagePower, Bands, FrequenciesPeriodic), 1, 'omitnan'));

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PowerBands, 'PeriodicPower');

    % detect peaks in periodic power
    PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FrequenciesPeriodic, Bands);

    Metadata(RecordingIdx, :) = oscip.utils.fill_table_row(Metadata(RecordingIdx, :), ...
        BandLabels, ScoringLabels, PeaksByStageByBand, 'Peak');


    % plot the peak for posterity
    figure('Units','centimeters','Position',[0 0 20 6])
    chART.sub_plot([], [1 4], [1 1], [], 'true', '', Parameters.PlotProps.Manuscript);
    oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==1, strcmp(BandLabels, 'Iota'))
    Amp = Metadata.R_PeakAmplitude_Iota(RecordingIdx);
    BW = Metadata.R_PeakBandwidth_Iota(RecordingIdx);
    Peak = Metadata.R_PeakFrequency_Iota(RecordingIdx);

    Filename = extractBetween(Filepath, [Dataset, '\'], '.mat');
    File = replace(Filename, '_', ' ');
    title([File{1}, ' REM iota peak (', num2str(round(Amp, 2)), '+-',  num2str(round(BW, 1)), ' miV)'])

        chART.sub_plot([], [1 4], [1 2], [], 'true', '', Parameters.PlotProps.Manuscript);
chART.plot.eeglab_topoplot(squeeze(PeriodicStagePower(:, 5, dsearchn(FrequenciesPeriodic', Peak))), Chanlocs, [], [], [], 'Linear', Parameters.PlotProps.Manuscript);

    chART.sub_plot([], [1 4], [1 3], [], 'true', '', Parameters.PlotProps.Manuscript);
    oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==-3, strcmp(BandLabels, 'Iota'))
    title('N3')

     chART.sub_plot([], [1 4], [1 4], [], 'true', '', Parameters.PlotProps.Manuscript);
         Peak = Metadata.N3_PeakFrequency_Iota(RecordingIdx);

chART.plot.eeglab_topoplot(squeeze(PeriodicStagePower(:, 1, dsearchn(FrequenciesPeriodic', Peak))), Chanlocs, [], [], [], 'Linear', Parameters.PlotProps.Manuscript);


    chART.save_figure([Filename{1}, '_REMpeak.png'], fullfile(SourcePower, Dataset), Parameters.PlotProps.Manuscript)


    if mod(RecordingIdx, 50) ==0
        close all
    end

    Metadata.Exists(RecordingIdx) = true;
    disp(['Finished ', Filepath])
end


save(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs')
