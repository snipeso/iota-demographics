% Tracks periodic band power across sleep cycles. Uses cycle detection
% on the scoring, then averages band power within the REM portion of each
% cycle. Band power is computed at each recording's individual peak frequency
% (from Analysis2). Produces a table where each row is a REM bout with:
% cycle index, REM amount, fragmentation metrics, and per-band periodic power.
% Inputs:  Specparam mat files; AllStagePeaksByBand.mat (for individual peak frequencies)
% Outputs: CyclePeriodicActivity.mat (CycleData, Metadata)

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
PlotProps = Parameters.PlotProps.Manuscript;

MinPeakProminance = Parameters.MinPeakProminance;
MinPeakDistance = Parameters.MinPeakDistance;

DrawPlots = true;

%%% cache
SourcePower = Paths.SourcePower;
CacheDir = Paths.Cache;
CacheWholeNightName = 'AllStagePeaksByBand.mat';
CacheCycleName = 'CyclePeriodicActivity.mat';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

load(fullfile(CacheDir, CacheWholeNightName), 'Metadata', 'ScoringLabels', 'ScoringIndexes', 'Chanlocs')

Metadata(:, contains(Metadata.Properties.VariableNames, '_Power_')) = [];

nRecordings = size(Metadata, 1);

Metadata = oscip.utils.setup_blank_columns(Metadata, {''}, {''}, {'CycleStart', 'CycleIdx', 'CycleDur', 'REMDur', 'meanREMDur', 'prcntREM', 'nREMbouts', 'stageChangeRate'});
Metadata = oscip.utils.setup_blank_columns(Metadata, BandLabels, {''}, {'CustomPower'});

CycleData = table();

%%% colors for optional timecourse plot
PlotBands = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};
PlotColors = [chART.color_picker(1, '', 'green');
    chART.color_picker(1, '', 'blue');
    chART.color_picker(1, '', 'purple');
    chART.color_picker(1, '', 'yellow');
    chART.color_picker(1, '', 'red')];


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:nRecordings

    [Filepath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    if ~exist(Filepath, 'file');  continue;   end

    load(Filepath, 'EpochPower', 'Frequencies', 'PeriodicPower', 'FrequenciesPeriodic', ...
        'Artefacts', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'ScoringLabels', 'Time') % TODO: rerun everything with simplified artefact detection

    if isempty(EpochPower);  continue;   end

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

    EpochLength = Parameters.EpochLengths.(Dataset);
    MinEpochs = ceil(Parameters.MinStageMinutes/EpochLength);

    %%% REM-specific periodic power using whole-night aperiodic fit
    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPower, Frequencies, Scoring, 1, MinEpochs, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

    %%% per-epoch band power at individual peak frequency
    isREM = Scoring == 1;
    nEpochsTotal = size(PeriodicPower, 2);
    BandPowerByEpoch = nan(nBands, nEpochsTotal);

    for BandIdx = 1:nBands
        Frequency = Metadata.(['R_PeakFrequency_', BandLabels{BandIdx}])(RecordingIdx);
        Bandwidth = Metadata.(['R_PeakBandwidth_', BandLabels{BandIdx}])(RecordingIdx);

        if isnan(Frequency)
            Range = Bands.(BandLabels{BandIdx});
        else
            Range = Frequency + [-Bandwidth, Bandwidth];
        end

        RangeIndexes = sort(dsearchn(FrequenciesPeriodic', Range(:)));
        Power = squeeze(mean(PeriodicPower(:, :, RangeIndexes(1):RangeIndexes(2)), 3, 'omitnan'));
        BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
        BandPowerByEpoch(BandIdx, :) = mean(Power(BandChannels, :), 1, 'omitnan');
    end

  

    %%% loop through cycles and average band power within each REM bout
    [CycleStarts, CycleEnds] = sprep.scoring.detect_sleep_cycles(Scoring, EpochLength);

    for CycleIdx = 1:numel(CycleStarts)
        Start = CycleStarts(CycleIdx);
        End = CycleEnds(CycleIdx);
        Scores = isREM;
        Scores(1:Start-1) = false;
        Scores(End+1:end) = false;

        if ~any(Scores)
            continue
        end

        Row = Metadata(RecordingIdx, :);
        Row.CycleStart = Time(Start);
        Row.CycleIdx = CycleIdx;
        nEpochs = (End-Start)+1;
        Row.CycleDur = nEpochs*EpochLength/60;
        Row.REMDur = nnz(Scores)*EpochLength/60;
        Row.prcntREM = nnz(Scores)/numel(Scores);

        [REMStarts, REMEnds] = sprep.utils.data2windows(Scores);
        Row.meanREMDur = mean(REMEnds-REMStarts)*EpochLength/60;
        Row.nREMbouts = numel(REMStarts);
        Row.stageChangeRate =  Row.nREMbouts/Row.REMDur;

        for BandIdx = 1:nBands
            Row.(['CustomPower_', BandLabels{BandIdx}]) = mean(BandPowerByEpoch(BandIdx, Start:End), 'omitnan');
        end
        CycleData = cat(1, CycleData, Row);
    end
      %%% optional timecourse plot
    if DrawPlots
        close all

        % %suggested function: plot_band_timecourse(Time, Scoring, BandPowerByEpoch, BandLabels, PlotBands, PlotColors, Filepath, Dataset, Parameters)
        Time(Time == 0) = nan; % zeros are a data quality issue, not true midnight
        figure('Units','centimeters', 'Position',[0 0 18 12])
        chART.sub_plot([], [2 1], [1 1], [], true, '', PlotProps)
        hold on
        plot(Time, mat2gray(Scoring), 'Color',[.7 .7 .7], 'HandleVisibility','off')
        for PlotIdx = 1:numel(PlotBands)
            BandIdx = strcmp(BandLabels, PlotBands{PlotIdx});
            if ~any(BandIdx)
                continue
            end
            plot(Time, smoothdata(BandPowerByEpoch(BandIdx, :), 'movmean', 30, 'omitnan'), 'LineWidth', 2, ...
                'Color', PlotColors(PlotIdx, :))
        end
        Core = extractBetween(Filepath, [Dataset, '\'], '.mat');
        Filename = ['Bandcourses_', Core{1}, '.png'];
        Path = extractBefore(Filepath, Core{1});
        legend(PlotBands, 'Location','northwest')
        xlabel('Time (h)')
        axis tight
        Ax1= gca;

        chART.sub_plot([], [2 1], [2 1], [], true, '', PlotProps)
        sprep.plot.sleep_cycles(Scoring, Time, CycleStarts, CycleEnds, ScoringIndexes, ScoringLabels)
        xlim([0, max(Time)])
        Ax2= gca;
        linkaxes([Ax1, Ax2], 'x')
        chART.save_figure(Filename, Path, Parameters.PlotProps.Manuscript)
    end

    disp(['Finished ', num2str(RecordingIdx), '/', num2str(nRecordings)])
end

save(fullfile(CacheDir, CacheCycleName), 'CycleData', 'Metadata')
