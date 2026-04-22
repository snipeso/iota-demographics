clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters 

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;
Channels = Parameters.Channels;
AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
PlotProps = Parameters.PlotProps.Manuscript;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')
MetadataByBand = Metadata;

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'TransitionTime', 'Metadata', 'BandLabels')
TransitionMetadata = Metadata;
TransitionBandLabels = BandLabels;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process example spectrum and custom bands

ExampleFile = 'P083_BMSSL_Session1.mat';
ExampleYLim = [-.07 1];
ExampleParts = split(extractBefore(ExampleFile, '.mat'), '_');
ExampleFilepath = fullfile(Paths.Processed, "Specparam", ExampleParts{2}, ExampleFile);

load(ExampleFilepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', ...
    'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time', 'ScoringLabels')

ExamplePeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
ExampleTime = Time;
ExampleScoring = Scoring;
ExampleScoringIndexes = ScoringIndexes;
ExampleScoringLabels = ScoringLabels;
ExampleFrequencies = FrequenciesPeriodic;
ExampleChanlocs = Chanlocs;

RowIdx = strcmp(MetadataByBand.Participant, ExampleParts{1}) & ...
    MetadataByBand.Session == str2double(extractAfter(ExampleParts{3}, 'Session'));

CustomBands_AllStages = oscip.utils.bandtable2struct( ...
    MetadataByBand(RowIdx, :), Bands, ExampleScoringLabels, []);
CustomBands = struct();
CustomBands.Theta = CustomBands_AllStages(5).Theta;
CustomBands.Sigma = CustomBands_AllStages(2).Sigma;
CustomBands.Beta = CustomBands_AllStages(5).Beta;
CustomBands.Iota = CustomBands_AllStages(5).Iota;
CustomBandLabels = fieldnames(CustomBands);
CustomBandColors = select_band_colors(CustomBandLabels);

ExampleStagePower = oscip.average.stages(ExamplePeriodicPower, ExampleScoring, ExampleScoringIndexes, 10);
ExampleStagePower = squeeze(mean( ...
    ExampleStagePower(labels2indexes(Channels.coreEEG, ExampleChanlocs), :, :), ...
    1, 'omitnan'));

ExampleBandPower = band_timecourses( ...
    ExamplePeriodicPower, ExampleFrequencies, ExampleChanlocs, CustomBands, Channels);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process panel C data

SummaryBandLabels = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};
nSummaryBands = numel(SummaryBandLabels);
SummaryColors = flip(select_band_colors(SummaryBandLabels, 3));
SummaryLegend = {'Power', 'Periodic power', 'Peak amplitude'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process transition data for panel D and supplementary figure

TransitionMetadata.Indexes = transpose(1:size(TransitionMetadata, 1));
OutofREMTransitionMetadata.Indexes = transpose(1:size(OutofREMTransitionMetadata, 1));
TransitionMetadata.Bandwidth = TransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
OutofREMTransitionMetadata.Bandwidth = ...
    OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

TransitionTimeMinutes = TransitionTime / 60;

KeepBands = ~ismember(TransitionBandLabels, {'Delta', 'Alpha', 'Gamma'});
TransitionBandLabels = TransitionBandLabels(KeepBands);
TransitionsIntoREM = TransitionsIntoREM(:, KeepBands, :);
TransitionsOutofREM = TransitionsOutofREM(:, KeepBands, :);
OutofREMTransitionsByBout = OutofREMTransitionsByBout(:, KeepBands, :);

nTransitionBands = numel(TransitionBandLabels);
for BandIdx = 1:nTransitionBands
    BandName = TransitionBandLabels{BandIdx};
    MetadataRM = TransitionMetadata.Indexes( ...
        TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    OutofREMAmplitudeRM = OutofREMTransitionMetadata.Indexes( ...
        OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    TransitionsIntoREM(MetadataRM, BandIdx, :) = nan;
    TransitionsOutofREM(MetadataRM, BandIdx, :) = nan;
    OutofREMTransitionsByBout(OutofREMAmplitudeRM, BandIdx, :) = nan;
end

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, TransitionMetadata, 'Participant');
[TransitionsOutofREM, TransitionMetadata, ~] = average_by_metadata(TransitionsOutofREM, TransitionMetadata, 'Participant');

SmoothEpochs = 10;
TransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
TransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');
OutofREMTransitionsByBout = movmean(OutofREMTransitionsByBout, SmoothEpochs, 3, 'omitnan');

TransitionBandColors = select_band_colors(TransitionBandLabels);
TransitionYLim = [-1.2 1];

PostREMCategoryLabels = {'0%', '<50%', '50-80%', '90-100%'};
OutofREMTransitionMetadata.PostREMCategory = ones(size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.PostREMCategory( ...
    OutofREMTransitionMetadata.PostWindowREMPercent > 0 & ...
    OutofREMTransitionMetadata.PostWindowREMPercent <= 50) = 2;
OutofREMTransitionMetadata.PostREMCategory( ...
    OutofREMTransitionMetadata.PostWindowREMPercent > 50 & ...
    OutofREMTransitionMetadata.PostWindowREMPercent <= 80) = 3;
OutofREMTransitionMetadata.PostREMCategory( ...
    OutofREMTransitionMetadata.PostWindowREMPercent > 80) = 4;

BandwidthLabels = {'Narrow-band', 'Broad-band'};
PostREMColors = select_band_colors(TransitionBandLabels, numel(PostREMCategoryLabels) + 1);



%%%

CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData')

% CycleData(CycleData.R_PeakFrequency_Iota<27, :) = [];
CycleData(CycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = []; % based on corr between sessions TODO: in loop, for any peak

%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure 4
PlotProps = Parameters.PlotProps.Manuscript;

figure('Units', 'centimeters', 'Position', [0 0 24 20])
Grid = [3 3];


%%% A) spectra

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on

for BandIdx = 1:numel(CustomBandLabels)
    Range = CustomBands.(CustomBandLabels{BandIdx});
    patch([Range(1), Range(2), Range(2), Range(1)], ...
        [ExampleYLim(1), ExampleYLim(1), ExampleYLim(2), ExampleYLim(2)], ...
        CustomBandColors(BandIdx, :), ...
        'EdgeColor', 'none', 'FaceAlpha', .1, 'HandleVisibility', 'off');
end

plot_spectra_sessions( ...
    ExampleStagePower, ExampleFrequencies, ExampleScoringLabels, ExampleScoringIndexes, PlotProps)
ylim(ExampleYLim)
xlim(Parameters.FOOOF.FrequencyRange)


%%% B) time course of bands

chART.sub_plot([], Grid, [1 2], [1 2], true, 'B', PlotProps);

yyaxis right
hold on
ScoringColor = [.7 .7 .7];
plot(ExampleTime, ExampleScoring, 'Color', ScoringColor)
chART.set_axis_properties(PlotProps)
yticks(ExampleScoringIndexes)
yticklabels(ExampleScoringLabels)
set(gca, 'ycolor', ScoringColor)
ylim([-3.1 1.1])

yyaxis left
hold on
set(gca, 'YColor', 'k')
for BandIdx = 1:numel(CustomBandLabels)
    Band = smoothdata(ExampleBandPower(BandIdx, :), 'movmedian', 30, 'omitnan');
    Band = smoothdata(Band, 'loess', 50, 'omitnan');
    plot(ExampleTime, Band, '-', 'LineWidth', 2, 'Color', CustomBandColors(BandIdx, :));
end
legend(CustomBandLabels)
set(legend, 'itemtokensize', [10 10], 'location', 'northwest')
axis tight
ylim(ExampleYLim)
xlabel('Time (h)')
ylabel('Periodic power (pp)')


%%% C) Power v Periodic Power v peak amplitude

Grid = [3 nSummaryBands];
PlotProps.Axes.xPadding = 5;

for BandIdx = 1:nSummaryBands
    Band = SummaryBandLabels{BandIdx};

    Power = zscore(MetadataByBand{:, append(ExampleScoringLabels, ['_Power_', Band])}, 0, 2);
    PeriodicPower = zscore(MetadataByBand{:, append(ExampleScoringLabels, ['_PeriodicPower_', Band])}, 0, 2);

    PeriodicPeak = MetadataByBand{:, append(ExampleScoringLabels, ['_PeakAmplitude_', Band])};
    PeriodicPeak(PeriodicPeak < Parameters.AmplitudeThreshold) = nan;

    PeriodicPeak = zscore(PeriodicPeak, 0, 2);

    if BandIdx == 1
        Letter = 'C';
    else
        Letter = '';
    end

    Data = cat(3, Power, PeriodicPower, PeriodicPeak);

    chART.sub_plot([], Grid, [2 BandIdx], [], true, Letter, PlotProps);
    chART.plot.average_rows(Data, ExampleScoringLabels, SummaryLegend, 'IQ', PlotProps, SummaryColors(:, :, BandIdx))
    title(Band)
    ylim([-2 2])

    if BandIdx ~= 1
        legend off
    else
        ylabel('z-scores')
        set(legend, 'itemtokensize', [10 10], 'location', 'south')
    end
end


%%% D) transitions around REM

Grid = [3 3];

chART.sub_plot([], Grid, [3 1], [], true, 'D', PlotProps);
hold on
for BandIdx = 1:nTransitionBands
    Data = squeeze(TransitionsIntoREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', TransitionBandColors(BandIdx, :), ...
            'LineWidth', 2, 'DisplayName', TransitionBandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(TransitionYLim)
ylabel('z-scored power')
xlabel('Time (min)')
plot([0 0], TransitionYLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM onset')
legend('Location', 'southeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [3 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:nTransitionBands
    Data = squeeze(TransitionsOutofREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
            'Color', TransitionBandColors(BandIdx, :), ...
            'LineWidth', 2, 'DisplayName', TransitionBandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(TransitionYLim)
plot([0 0], TransitionYLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM offset')
xlabel('Time (min)')


%%% E: correlations with REM duration
PlotProps = Parameters.PlotProps.Manuscript;

PlotProps.Axes.xPadding = 15;
PlotProps.Axes.yPadding = 20;
Space = chART.sub_plot([], Grid, [3 3], [], true, 'E', PlotProps); axis off;
Space = chART.sub_plot([], Grid, [3 3], [], false, '', PlotProps);
MiniGrid = [2 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, false)
plot_scatter(CycleData.REMDur, CycleData.CustomPower_Theta, CustomBandColors(1, :), PlotProps)
title('Theta')

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotProps, Space, false)
plot_scatter(CycleData.REMDur, CycleData.CustomPower_Sigma, CustomBandColors(2, :), PlotProps)
title('Sigma')

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotProps, Space, false)
plot_scatter(CycleData.REMDur, CycleData.CustomPower_Beta,CustomBandColors(3, :), PlotProps)
title('Beta')
xlabel('REM duration (min)')
ylabel('Periodic power (pp)')

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotProps, Space, false)
plot_scatter(CycleData.REMDur, CycleData.CustomPower_Iota, CustomBandColors(4, :), PlotProps)
title('Iota')

chART.save_figure('Figure4_BandSpecificity.tif', ResultsFolder, PlotProps)



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4-1 transitions split by % REM

figure('Units', 'centimeters', 'Position', [0 0 12 25])
Grid = [numel(TransitionBandLabels), 2];

for BandIdx = 1:numel(TransitionBandLabels)
    for GroupIdx = 1:2
        KeepGroup = (OutofREMTransitionMetadata.Bandwidth == (GroupIdx == 2));
        chART.sub_plot([], Grid, [BandIdx, GroupIdx], [], true, '', PlotProps);
        hold on

        for BinIdx = numel(PostREMCategoryLabels):-1:1
            KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
            Data = squeeze(OutofREMTransitionsByBout(KeepGroup & KeepBin, BandIdx, :));
            if isvector(Data)
                Data = reshape(Data, 1, []);
            end
            ValidRows = any(~isnan(Data), 2);
            Data = Data(ValidRows, :);
            if ~isempty(Data)
                plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), ...
                    'Color', PostREMColors(BinIdx, :, BandIdx), ...
                    'LineWidth', 2, 'DisplayName', PostREMCategoryLabels{BinIdx})
            end
        end

        chART.set_axis_properties(PlotProps)
        xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])

        if BandIdx == 1
            title(BandwidthLabels{GroupIdx})
        end
        if GroupIdx == 1
            chART.plot.vertical_text(TransitionBandLabels{BandIdx}, .3, .5, PlotProps)
        end
        if BandIdx == 1 && GroupIdx == 2
            legend('Location', 'northwest')
            set(legend, 'ItemTokenSize', [10 10])
        end
        if BandIdx == numel(TransitionBandLabels)
            xlabel('Time (min)')
        end
        plot([0 0], ylim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    end
end

chART.save_figure('SupplFigure 4-1TransitionsOutofREM_ByBandwidthAndREM.svg', ResultsFolder, PlotProps)


function plot_scatter(X, Y, C, PlotProps)

Alpha = .3;
Size = 10;

scatter(X, Y, Size, C, 'filled', 'MarkerFaceAlpha', Alpha)
colormap(PlotProps.Color.Maps.Rainbow)
chART.set_axis_properties(PlotProps)
clim([3 70])
[R, p] = corr(X, Y, 'rows', 'complete');
Lines = lsline;
set(Lines, 'Color', 'k')

XLim = xlim;
YLim = ylim;
RText = regexprep(sprintf('%.2f', R), '^(-?)0\.', '$1.');
if p < .0001
    PText = 'p < .001';
else
    PText = ['p = ', regexprep(sprintf('%.3f', p), '^0\.', '.')];
end
text(XLim(1) + .05 * range(XLim), YLim(2) - .05 * range(YLim), ...
    ['R = ', RText, '; ', PText], ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'FontSize', PlotProps.Text.LegendSize, 'FontName', PlotProps.Text.FontName)
end
