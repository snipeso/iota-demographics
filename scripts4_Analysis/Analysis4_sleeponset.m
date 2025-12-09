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

ScoringLabels = Parameters.Labels.ScoringLabels;

BandwidthRange = Parameters.FOOOF.peak_width_limits; % for fooof periodic peaks
MinTime = Parameters.MinTime; % at least 2 minutes of data

FittingFrequencyRange = Parameters.FOOOF.FrequencyRange;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;
MinCleanChannels = Parameters.MinChannels;

MinStageData = 60*5; % 10 minutes

MeanSmoothSpan = 2;
MedianSmoothSpan = 2;

% parameters for identifying peak oscillation per band
Settings = oscip.default_settings();
Settings.PeakBandwidthMax = 20;
Settings.DistributionBandwidthMax = 20; % how much jitter there can be across periodic peaks

SourcePower =  fullfile(Paths.Processed, 'Specparam');

CacheDir = Paths.Cache;
CacheName = 'PeriodicParameters.mat';

% prepare metadata
Metadata = readtable(fullfile(Paths.Metadata));
Metadata = Metadata(contains(Metadata.Dataset, Datasets), :);

%%% set up blanks
nRecordings = size(Metadata, 1);
nStages = numel(ScoringLabels);

AllPeriodicPeaks = table();

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, {'SleepOnset', 'TradSleepOnset'});

for FileIdx = 1:nRecordings

    %%% load data
    Dataset = Metadata.Dataset{FileIdx};
    Participant = Metadata.Participant{FileIdx};
    Session = ['Session', num2str(Metadata.Session(FileIdx))];
    EpochLength = Parameters.EpochLengths.(Dataset);

    File = [Participant, '_', Dataset, '_', Session, '.mat'];
    Filepath = fullfile(SourcePower, Dataset, File);

    if ~exist(Filepath, 'file')
        continue
    end

    load(Filepath,  'Exponents', 'Chanlocs', 'Time', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'EpochPower')

    MinEpochs = ceil(MinStageData/EpochLength);
    if all(isnan(Scoring))
        continue
    end

    
    ExponentsNoART = mean(Exponents(labels2indexes(Channels.MainEEG, Chanlocs), :), 1, 'omitnan');
    Exponents = sprep.remove_artefacts(Exponents, Artefacts);
    Exponents = mean(Exponents(labels2indexes(Channels.MainEEG, Chanlocs), :), 1, 'omitnan');

    [Metadata.TradSleepOnset(FileIdx), ...
        Metadata.SleepOnset(FileIdx), Metadata.OnsetSpeed(FileIdx), ...
        Metadata.WakeExponent(FileIdx), Metadata.N3Exponent(FileIdx), ...
        Metadata.OnsetRMSE(FileIdx), Metadata.PreSleepSD(FileIdx), Trend, TimeOnset, ExponentsOnset] = ...
        oscip.detect.sleep_onset(Scoring, Exponents, Time, MinEpochs);


    YLims = [min(Exponents), max(Exponents)];
    ScoringPlot = -Scoring;
    ScoringPlot = (ScoringPlot - min(ScoringPlot)) ./ (max(ScoringPlot)-min(ScoringPlot)) * diff(YLims) + YLims(1);

    if isempty(TimeOnset) || all(isnan(TimeOnset))
        continue
    end

    figure
    hold on
    KeptScores = 1:dsearchn(Time', TimeOnset(end));
    plot(Time, ScoringPlot, 'Color', [.7 .7 .7], 'LineWidth', 2, 'HandleVisibility','off')
    scatter(Time, ExponentsNoART, 'MarkerEdgeColor', [.7 .7 .7])
    chART.set_axis_properties(Parameters.PlotProps.Manuscript);
    scatter(TimeOnset, ExponentsOnset, 'filled', 'MarkerFaceColor',oscip.plot.color_picker(1), 'MarkerFaceAlpha',.5, 'HandleVisibility', 'off')
    plot(TimeOnset, Trend, 'Color', 'k', 'LineWidth',2, 'HandleVisibility','off')
    plot([Metadata.TradSleepOnset(FileIdx), Metadata.TradSleepOnset(FileIdx)], YLims, '--', 'Color', [.5 .5 .5])
    plot([Metadata.SleepOnset(FileIdx), Metadata.SleepOnset(FileIdx)], YLims, ':',  'Color', oscip.plot.color_picker(1, '', 'red'), 'LineWidth',2)
    legend({'Trad sleep onset', 'Exponent sleep onset'}, 'Location','northeast')
    ylim(YLims)
    title([replace(File, '_', ' '), ' OnsetSpeed = ', num2str(Metadata.OnsetSpeed(FileIdx),  '%.2f'), ...
        '; RMSE = ', num2str(Metadata.OnsetRMSE(FileIdx), '%.2f'), ...
        '; SD = ' num2str(Metadata.PreSleepSD(FileIdx), '%.2f')])
    xlabel('Time (h)')
    ylabel('Sleep depth')
    xlim([0, TimeOnset(end)+0.5])
    set(gca, 'ydir', 'reverse')

    chART.save_figure(replace(File, '.mat', '_sleeponset.png'), fullfile(SourcePower, Dataset), Parameters.PlotProps.Manuscript)

    disp([num2str(FileIdx), '/', num2str(nRecordings)])
    if mod(FileIdx,50)==0
        close all
    end
end



save(fullfile(CacheDir, CacheName), 'Metadata',  ...
    'Bands', 'ScoringIndexes', 'ScoringLabels', 'AllPeriodicPeaks')

