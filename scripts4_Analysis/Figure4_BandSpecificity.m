% Figure 4: iota is stage- and frequency-band-specific. Shows custom band
% detection on an example, band power timecourses, power vs periodic power
% vs peak amplitude across stages, transitions around REM onset/offset, and
% correlations of iota power with REM bout duration.
% Suppl Fig 4-1: out-of-REM transitions split by bandwidth and subsequent REM%.
% Inputs: AllStagePeaksByBand.mat, Transitions.mat, CyclePeriodicActivity.mat,
%         one example Specparam mat file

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

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));

SmoothEpochs = 6;
NaNThreshold = 0.7;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'Top10ChannelsREMBands')
[Metadata] = adjust_metadata(Metadata, false);


load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'IntoREMTransitionsByBout', 'IntoREMTransitionMetadata', ...
    'IntoREMStagesByBout', ...
    'TransitionTime', 'UniqueMetadata', 'BandLabels', ...
 'NewEpochLength')
TransitionMetadata = UniqueMetadata;
TransitionBandLabels = BandLabels;

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')

AllCycleData = adjust_metadata(AllCycleData, false);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process transition data (used in panel D and Suppl)

TransitionMetadata.Indexes = transpose(1:size(TransitionMetadata, 1)); % TODO: figure out can use rwo RecordingIndex?
OutofREMTransitionMetadata.Indexes = transpose(1:size(OutofREMTransitionMetadata, 1));
TransitionMetadata.Bandwidth = TransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
OutofREMTransitionMetadata.Bandwidth = OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
IntoREMTransitionMetadata.Bandwidth  = IntoREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;

KeepBands = ~ismember(TransitionBandLabels, {'Delta', 'Alpha', 'Gamma'});
TransitionBandLabels = TransitionBandLabels(KeepBands);
TransitionsIntoREM = TransitionsIntoREM(:, KeepBands, :);
TransitionsOutofREM = TransitionsOutofREM(:, KeepBands, :);
OutofREMTransitionsByBout = OutofREMTransitionsByBout(:, KeepBands, :);
IntoREMTransitionsByBout  = IntoREMTransitionsByBout(:, KeepBands, :);
nTransitionBands = numel(TransitionBandLabels);

for BandIdx = 1:nTransitionBands
    BandName = TransitionBandLabels{BandIdx};
    MetadataRM = TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    OutofREMAmplitudeRM = OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    IntoREMAmplitudeRM  = IntoREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold;
    RM = all(TransitionsIntoREM(:, BandIdx, :)==0, 3); % TODO figure out why there are zeros
    RM = RM | MetadataRM;
    TransitionsIntoREM(RM, BandIdx, :) = nan;
    RM = all(TransitionsOutofREM(:, BandIdx, :)==0, 3);
    RM = RM | MetadataRM;
    TransitionsOutofREM(RM, BandIdx, :) = nan;
    RM = all(OutofREMTransitionsByBout(:, BandIdx, :)==0, 3);
    RM = RM | OutofREMAmplitudeRM;
    OutofREMTransitionsByBout(RM, BandIdx, :) = nan;
    RM = all(IntoREMTransitionsByBout(:, BandIdx, :)==0, 3);
    RM = RM | IntoREMAmplitudeRM;
    IntoREMTransitionsByBout(RM, BandIdx, :) = nan;
end

[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, TransitionMetadata, 'Participant');
[TransitionsOutofREM, TransitionMetadata, ~] = average_by_metadata(TransitionsOutofREM, TransitionMetadata, 'Participant');


%%% categorize pre/post-REM windows for Suppl
OutofREMTransitionMetadata.PostREMCategory = ones(size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent > 0  & OutofREMTransitionMetadata.PostWindowREMPercent <= 50) = 2;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent > 50 & OutofREMTransitionMetadata.PostWindowREMPercent <= 80) = 3;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent > 80) = 4;

IntoREMTransitionMetadata.PreREMCategory = ones(size(IntoREMTransitionMetadata, 1), 1);
IntoREMTransitionMetadata.PreREMCategory(IntoREMTransitionMetadata.PreWindowREMPercent > 0  & IntoREMTransitionMetadata.PreWindowREMPercent <= 50) = 2;
IntoREMTransitionMetadata.PreREMCategory(IntoREMTransitionMetadata.PreWindowREMPercent > 50 & IntoREMTransitionMetadata.PreWindowREMPercent <= 80) = 3;
IntoREMTransitionMetadata.PreREMCategory(IntoREMTransitionMetadata.PreWindowREMPercent > 80) = 4;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Process cycle data (used in panel E)


for BandIdx = 1:numel(BandLabels)
    AllCycleData.(['CustomPower_' BandLabels{BandIdx}])(AllCycleData.(['R_PeakAmplitude_', BandLabels{BandIdx}]) < AmplitudeThreshold) = nan;
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure 4

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 35;
Grid = [3 3];

TransitionBandColors = select_band_colors(TransitionBandLabels);

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 24])

%%% A) example spectra with custom band patches, B) band power timecourses

ExampleFile = 'P083_BMSSL_Session1.mat';
ExampleParts = split(extractBefore(ExampleFile, '.mat'), '_');
ExampleFilepath = fullfile(Paths.Processed, "Specparam", ExampleParts{2}, ExampleFile);

load(ExampleFilepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', ...
    'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time', 'ScoringLabels')
ExamplePeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

RowIdx = strcmp(Metadata.Participant, ExampleParts{1}) & ...
    Metadata.Session == str2double(extractAfter(ExampleParts{3}, 'Session'));

CustomBands_AllStages = oscip.utils.bandtable2struct(Metadata(RowIdx, :), Bands, ScoringLabels, []);
CustomBands = struct();
CustomBands.Theta = CustomBands_AllStages(5).Theta;
CustomBands.Sigma = CustomBands_AllStages(2).Sigma;
CustomBands.Beta  = CustomBands_AllStages(5).Beta;
CustomBands.Iota  = CustomBands_AllStages(5).Iota;
CustomBandLabels = fieldnames(CustomBands);
CustomBandColors = select_band_colors(CustomBandLabels);

ExampleStagePower = oscip.average.stages(ExamplePeriodicPower, Scoring, ScoringIndexes, 10);
ExampleStagePower = squeeze(mean( ...
    ExampleStagePower(labels2indexes(Channels.coreEEG, Chanlocs), :, :), 1, 'omitnan'));

Top10Example = squeeze(Top10ChannelsREMBands(RowIdx, :, :));
ExampleChannels = struct();
for BandIdx = 1:numel(CustomBandLabels)
    BandRow = find(strcmp(BandLabels, CustomBandLabels{BandIdx}));
    Labels = Top10Example(BandRow, :);
    Labels(isnan(Labels)) = [];
    ExampleChannels.(CustomBandLabels{BandIdx}) = Labels;
end
ExampleBandPower = band_timecourses(ExamplePeriodicPower, FrequenciesPeriodic, Chanlocs, CustomBands, ExampleChannels);

ExampleYLim = [-.07 1.1];

chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on
for BandIdx = 1:numel(CustomBandLabels)
    Range = CustomBands.(CustomBandLabels{BandIdx});
    patch([Range(1), Range(2), Range(2), Range(1)], ...
        [ExampleYLim(1), ExampleYLim(1), ExampleYLim(2), ExampleYLim(2)], ...
        CustomBandColors(BandIdx, :), 'EdgeColor', 'none', 'FaceAlpha', .1, 'HandleVisibility', 'off');
end
plot_spectra_sessions(ExampleStagePower, FrequenciesPeriodic, ScoringLabels, ScoringIndexes, PlotProps)
ylim(ExampleYLim)
xlim(Parameters.FOOOF.FrequencyRange)

ShiftTopRow = .3;
Ax = gca;
Ax.Units = 'centimeters';
Ax.Position(2) = Ax.Position(2)+ShiftTopRow;
Ax.Position(4) = Ax.Position(4)-ShiftTopRow;


%%% B) band power timecourses
chART.sub_plot([], Grid, [1 2], [1 2], true, 'B', PlotProps);

yyaxis right
hold on
ScoringColor = [.7 .7 .7 .3];
plot(Time, Scoring, 'Color', ScoringColor)
chART.set_axis_properties(PlotProps)
yticks(ScoringIndexes)
yticklabels(ScoringLabels)
set(gca, 'ycolor', ScoringColor(1:3))
ylim([-3.1 1.2])

yyaxis left
hold on
set(gca, 'YColor', 'k')
for BandIdx = 1:numel(CustomBandLabels)
    Band = smoothdata(ExampleBandPower(BandIdx, :), 'movmedian', 30, 'omitnan');
    Band = smoothdata(Band, 'loess', 50, 'omitnan');
    if BandIdx == numel(CustomBandLabels)
        Width = 3;
        Transparancy = 1;
    else
        Width = 2;
        Transparancy = 0.75;
    end
    plot(Time, Band, '-', 'LineWidth', Width, 'Color', [CustomBandColors(BandIdx, :), Transparancy]);
end
legend(CustomBandLabels)
set(legend, 'itemtokensize', [10 10], 'location', 'northwest', 'FontSize', PlotProps.Text.LegendSize)
axis tight
ylim(ExampleYLim)
xlabel('Time (h)')
ylabel('Periodic power (pp)')

Ax = gca;
Ax.Units = 'centimeters';
Ax.Position(2) = Ax.Position(2)+ShiftTopRow;
Ax.Position(4) = Ax.Position(4)-ShiftTopRow;

%%% C) power vs periodic power vs peak amplitude by stage
SummaryBandLabels = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};
nSummaryBands = numel(SummaryBandLabels);
SummaryColors = flip(select_band_colors(SummaryBandLabels, 3));
SummaryLegend = {'Log power', 'Periodic power', 'Peak amplitude'};
Grid = [3 nSummaryBands];

PlotPropsMini = PlotProps;
PlotPropsMini.Axes.xPadding = 5;

for BandIdx = 1:nSummaryBands
    Band = SummaryBandLabels{BandIdx};

    Power = zscore(Metadata{:, append(ScoringLabels, ['_Power_', Band])}, 0, 2);
    PeriodicPower = zscore(Metadata{:, append(ScoringLabels, ['_PeriodicPower_', Band])}, 0, 2);
    PeriodicPeak = Metadata{:, append(ScoringLabels, ['_PeakAmplitude_', Band])};
    PeriodicPeak = zscore(PeriodicPeak, 0, 2);

    Letter = ''; if BandIdx == 1; Letter = 'C'; end

    chART.sub_plot([], Grid, [2 BandIdx], [], true, Letter, PlotPropsMini);
    chART.plot.average_rows(cat(3, Power, PeriodicPower, PeriodicPeak), ScoringLabels, SummaryLegend, 'IQ', PlotPropsMini, SummaryColors(:, :, BandIdx));
    title(Band)
    ylim([-2.5 2.5])
    if BandIdx == 1
        ylabel('z-scores')
    end
    if BandIdx ~= 1
        legend off
    else
        set(legend, 'itemtokensize', [10 10], 'location', 'northeast', 'FontSize', PlotPropsMini.Text.LegendSize)
    end
    add_peak_count_bar(Metadata, Band, ScoringLabels, [.6 .6 .6], BandIdx == nSummaryBands, PlotPropsMini);
end


%%% D) transitions around REM onset and offset
PlotProps.Axes.yPadding = 2;
Grid = [3 6];
TransitionYLim = [-1 1];

PlotPropsMini = PlotProps;
PlotPropsMini.Axes.xPadding = 1;
PlotPropsMini.Axes.yPadding = 1;

chART.sub_plot([], Grid, [3 1], [1 3], true, 'D', PlotProps); axis off;
SpaceD = chART.sub_plot([], Grid, [3 1], [1 3], false, '', PlotProps);
MiniGrid = [1 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotPropsMini, SpaceD, true);
plot_rem_transition(TransitionsIntoREM, TransitionTime, TransitionBandColors, TransitionBandLabels, CustomBandLabels, SmoothEpochs, NaNThreshold, TransitionYLim, PlotProps)
ylabel('z-scored power')
xlabel('Time (min)')
title('Onset REM')
legend('Location', 'northwest')
set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize);

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotPropsMini, SpaceD, true)
plot_rem_transition(TransitionsOutofREM, TransitionTime, TransitionBandColors, TransitionBandLabels, CustomBandLabels, SmoothEpochs, NaNThreshold, TransitionYLim, PlotProps)
title('Offset REM')
xlabel('Time (min)')


%%% E) transitions into REM for beta and iota, split by prior REM%
REMCategoryLabels = {'0%', '<50%', '50-80%', '>80%'};
REMColors = select_band_colors(TransitionBandLabels, numel(REMCategoryLabels) + 1);
BetaIotaBandLabels = {'Beta', 'Iota'};
TransitionYLimSplit = [-1.3 .7];

chART.sub_plot([], Grid, [3 4], [], true, 'E', PlotProps); axis off;
chART.sub_plot([], Grid, [3 5], [1 2], true, 'F', PlotProps); axis off;

SpaceE = chART.sub_plot([], Grid, [3 4], [], false, '', PlotProps);
MiniGridE = [2 1];
PlotPropsMini.Text.TitleSize = PlotProps.Text.AxisSize;
PlotPropsMini.Text.AxisSize = PlotPropsMini.Text.LegendSize;


for SubBandIdx = 1:numel(BetaIotaBandLabels)
    BandName = BetaIotaBandLabels{SubBandIdx};
    BandIdx = find(strcmp(TransitionBandLabels, BandName));

    chART.sub_figure(MiniGridE, [SubBandIdx, 1], [], '', PlotPropsMini, SpaceE, true)
    hold on
    for BinIdx = numel(REMCategoryLabels):-1:1
        KeepBin = IntoREMTransitionMetadata.PreREMCategory == BinIdx;
        Data = squeeze(IntoREMTransitionsByBout(KeepBin, BandIdx, :));
        Data = Data(any(~isnan(Data), 2), :);
        if ~isempty(Data)
            plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), ...
                'Color', REMColors(BinIdx, :, BandIdx), 'LineWidth', 1.5, 'DisplayName', REMCategoryLabels{BinIdx})
        end
    end
    chART.set_axis_properties(PlotPropsMini)
    xlim([TransitionTime(1), TransitionTime(end)])
    ylim(TransitionYLimSplit)
    plot([0 0], TransitionYLimSplit, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    title(BandName)



    if SubBandIdx == numel(BetaIotaBandLabels)
        xlabel('Time (min)');
        ylabel('Periodic power (pp)')
    else
        legend('Location', 'southeast')
        set(legend, 'ItemTokenSize', [3 3], 'FontSize', PlotProps.Text.LegendSize)
    end

    Ax = gca;
    Ax.Units = 'centimeters';
    Ax.Position(1) =  Ax.Position(1)-0.3;
    Ax.Position(3) =  Ax.Position(3)+0.3;
end


%%% F) iota power vs REM bout duration per cycle
% PlotProps.Axes.xPadding = 15;
% PlotProps.Axes.yPadding = 20;
SpaceF = chART.sub_plot([], Grid, [3 5], [1 2], false, '', PlotProps);
MiniGrid = [2 2];

chART.sub_figure(MiniGrid, [1, 1], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Theta, CustomBandColors(1, :), PlotPropsMini)
title('Theta')

chART.sub_figure(MiniGrid, [1, 2], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Sigma, CustomBandColors(2, :), PlotPropsMini)
title('Sigma')

chART.sub_figure(MiniGrid, [2, 1], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Beta, CustomBandColors(3, :), PlotPropsMini)
title('Beta')
xlabel('REM duration (min)')
ylabel('Periodic power (pp)')

chART.sub_figure(MiniGrid, [2, 2], [], '', PlotPropsMini, SpaceF, true);
plot_scatter(AllCycleData.REMDur, AllCycleData.CustomPower_Iota, CustomBandColors(4, :), PlotPropsMini)
title('Iota')
chART.save_figure('Figure4_BandSpecificity.tif', MainResultsFolder, PlotProps)

%% Stats table for panel C: REM vs each non-REM stage per band
% Paired t-tests; cells are "t / FDR-p / Cohen's d". FDR is applied across
% all bands x non-REM stages in the table simultaneously.

REMStageName = 'R';
NonREMStages = ScoringLabels(~strcmp(ScoringLabels, REMStageName));
StatsBands = SummaryBandLabels; % {'Theta','Alpha','Sigma','Beta','Iota'}
StatsMetrics = {'PeriodicPower', 'Power', 'PeakAmplitude'};

MetadataUnique = unique_metadata(Metadata, 'Participant', true);

for MetricIdx = 1:numel(StatsMetrics)
    Metric = StatsMetrics{MetricIdx};
    Pvals = nan(numel(StatsBands), numel(NonREMStages));
    Tvals = nan(numel(StatsBands), numel(NonREMStages));
    Dvals = nan(numel(StatsBands), numel(NonREMStages));
    Nvals = zeros(numel(StatsBands), numel(NonREMStages));

    for BandIdx = 1:numel(StatsBands)
        Band = StatsBands{BandIdx};
        REMData = MetadataUnique.([REMStageName, '_', Metric, '_', Band]);
        for StageIdx = 1:numel(NonREMStages)
            StageData = MetadataUnique.([NonREMStages{StageIdx}, '_', Metric, '_', Band]);
            Diff = REMData - StageData;
            Valid = ~isnan(Diff);
            n = nnz(Valid);
            if n < 2; continue; end
            [~, p, ~, stats] = ttest(Diff(Valid));
            Pvals(BandIdx, StageIdx) = p;
            Tvals(BandIdx, StageIdx) = stats.tstat;
            Dvals(BandIdx, StageIdx) = mean(Diff(Valid)) / std(Diff(Valid));
            Nvals(BandIdx, StageIdx) = n;
        end
    end

    [~, ~, ~, Padj] = fdr_bh(Pvals(:), Parameters.Stats.Alpha, Parameters.Stats.ttest.dep);
    Padj = reshape(Padj, size(Pvals));

    StatsTable = table(StatsBands(:), 'VariableNames', {'Band'});
    for StageIdx = 1:numel(NonREMStages)
        Col = strings(numel(StatsBands), 1);
        for BandIdx = 1:numel(StatsBands)
            if isnan(Tvals(BandIdx, StageIdx))
                Col(BandIdx) = "NA";
            else
                Col(BandIdx) = sprintf('t = %.2f; p = %.3g; d = %.2f; N = %d', ...
                    Tvals(BandIdx, StageIdx), Padj(BandIdx, StageIdx), Dvals(BandIdx, StageIdx), Nvals(BandIdx, StageIdx));
            end
        end
        StatsTable.(NonREMStages{StageIdx}) = Col;
    end

    CSVPath = fullfile(MainResultsFolder, ['Figure4_StatsTable_REMvsNonREM_', Metric, '.csv']);
    writetable(StatsTable, CSVPath);
    fprintf('Wrote %s\n', CSVPath);
end
disp(StatsTable)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4-1: transitions by subsequent/prior REM%

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 5;
REMCategoryLabels = {'0%', '<50%', '50-80%', '>80%'};
REMColors = select_band_colors(TransitionBandLabels, numel(REMCategoryLabels) + 1);
MiniGrid = [numel(TransitionBandLabels), 2];
YLim = [-1 1];

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 22])

%%% Panel A: band power timecourses by prior/subsequent REM%
chART.sub_plot([], [1, 2], [1, 1], [], false, 'A', PlotProps); axis off;
SpaceA = chART.sub_plot([], [1, 2], [1, 1], [], false, '', PlotProps);

for BandIdx = 1:numel(TransitionBandLabels)

    %%% into-REM: prior REM% (column 1)
    chART.sub_figure(MiniGrid, [BandIdx, 1], [], '', PlotProps, SpaceA, true)
    hold on
    for BinIdx = numel(REMCategoryLabels):-1:1
        KeepBin = IntoREMTransitionMetadata.PreREMCategory == BinIdx;
        Data = squeeze(IntoREMTransitionsByBout(KeepBin, BandIdx, :));
        if isvector(Data); Data = reshape(Data, 1, []); end
        Data = Data(any(~isnan(Data), 2), :);
        if ~isempty(Data)
            plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), ...
                'Color', REMColors(BinIdx, :, BandIdx), 'LineWidth', 2, 'DisplayName', REMCategoryLabels{BinIdx})
        end
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTime(1), TransitionTime(end)])
    chART.plot.vertical_text(TransitionBandLabels{BandIdx}, .3, .5, PlotProps)
    if BandIdx == 1; title('Into REM'); legend('Location', 'southeast'); set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize); end
    if BandIdx == numel(TransitionBandLabels); xlabel('Time (min)'); end
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    ylim(YLim)

    %%% out-of-REM: subsequent REM% (column 2)
    chART.sub_figure(MiniGrid, [BandIdx, 2], [], '', PlotProps, SpaceA, true);
    hold on
    for BinIdx = numel(REMCategoryLabels):-1:1
        KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
        Data = squeeze(OutofREMTransitionsByBout(KeepBin, BandIdx, :));
        if isvector(Data); Data = reshape(Data, 1, []); end
        Data = Data(any(~isnan(Data), 2), :);
        if ~isempty(Data)
            plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), ...
                'Color', REMColors(BinIdx, :, BandIdx), 'LineWidth', 2, 'DisplayName', REMCategoryLabels{BinIdx})
        end
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTime(1), TransitionTime(end)])
    if BandIdx == 1; title('Out of REM'); end
    if BandIdx == numel(TransitionBandLabels); xlabel('Time (min)'); end
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    ylim(YLim)

end

%%% Panel B: stage proportions by prior/subsequent REM% bin
chART.sub_plot([], [1, 2], [1, 2], [], false, 'B', PlotProps); axis off;
SpaceB = chART.sub_plot([], [1, 2], [1, 2], [], false, '', PlotProps);

for BinIdx = 1:numel(REMCategoryLabels)

    %%% into-REM stages (column 1)
    chART.sub_figure(MiniGrid, [BinIdx, 1], [], '', PlotProps, SpaceB, true);
    KeepBin = IntoREMTransitionMetadata.PreREMCategory == BinIdx;
    plot_stacked_bar_stages(IntoREMStagesByBout(KeepBin, :, :), NewEpochLength, 'before', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    ylabel(REMCategoryLabels{BinIdx}, 'FontWeight','bold', 'FontSize',PlotProps.Text.TitleSize)
    if BinIdx == 1; title('Into REM'); legend('Location', 'northwest'); set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize); end
    if BinIdx ~= numel(REMCategoryLabels); xlabel(''); end

    %%% out-of-REM stages (column 2)
    chART.sub_figure(MiniGrid, [BinIdx, 2], [], '', PlotProps, SpaceB, true);
    KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
    plot_stacked_bar_stages(OutofREMStagesByBout(KeepBin, :, :), NewEpochLength, 'after', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    if BinIdx == 1; title('Out of REM'); end
    if BinIdx ~= numel(REMCategoryLabels); xlabel(''); end
    ylabel('')

end

chART.save_figure('SupplFigure 4-1TransitionsByREM.tif', SupplResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions
% %suggested function: move to functions/plot_scatter.m

function plot_rem_transition(TransitionData, TransitionTime, BandColors, BandLabels, CustomBandLabels, SmoothEpochs, NaNThreshold, YLim, PlotProps)
hold on
for BandIdx = 1:numel(BandLabels)
    Data = squeeze(TransitionData(:, BandIdx, :));
    if isvector(Data); Data = reshape(Data, 1, []); end
    Data = Data(any(~isnan(Data), 2), :);

    if BandIdx == numel(CustomBandLabels)
        Width = 3;
        Transparancy = 1;
    else
        Width = 2;
        Transparancy = 0.75;
    end

    if ~isempty(Data)
        plot(TransitionTime, nan_masked_mean(Data, SmoothEpochs, NaNThreshold), ...
            'Color', [BandColors(BandIdx, :), Transparancy], 'LineWidth', Width, 'DisplayName', BandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTime(1), TransitionTime(end)])
ylim(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
end


function add_peak_count_bar(Metadata, Band, ScoringLabels, GrayColor, ShowLabel, PlotProps)
PeakCols = append(ScoringLabels, ['_PeakAmplitude_', Band]);
Pct = sum(~isnan(Metadata{:, PeakCols}), 1) / size(Metadata, 1) * 100;

LeftAxes = gca;
XLim = xlim;
RightAxes = axes;
RightAxes.Position = LeftAxes.Position;
set(gca, 'YTick', [])
yyaxis right
bar(1:numel(ScoringLabels), Pct, 'FaceColor', 'w', 'EdgeColor', GrayColor, 'HandleVisibility','off');
chART.set_axis_properties(PlotProps)
RightAxes = gca;
RightAxes.Position(4) = RightAxes.Position(4)/4;
hold on
ylim([0 100])
yticks(0:50:100);
xlim(XLim)
set(gca, 'XTick', [], 'Color', 'none')
box off
set(gca, 'YColor', GrayColor, 'FontSize', PlotProps.Text.LegendSize)
if ShowLabel
    ylabel('% detected peaks')
end
end


function plot_scatter(X, Y, C, PlotProps)
scatter(X, Y, 10, C, 'filled', 'MarkerFaceAlpha', .3)
colormap(PlotProps.Color.Maps.Rainbow)
chART.set_axis_properties(PlotProps)
clim([3 70])
[R, p] = corr(X, Y, 'rows', 'complete');
Lines = lsline;
set(Lines, 'Color', 'k')
axis tight
XLim = xlim;
YLim = ylim;
RText = regexprep(sprintf('%.2f', R), '^(-?)0\.', '$1.');
if p < .001
    PText = 'p < .001';
else
    PText = ['p = ', regexprep(sprintf('%.3f', p), '^0\.', '.')];
end
text(XLim(1) + .05*range(XLim), YLim(2) - .05*range(YLim), ['R = ', RText, '; ', PText], ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'FontSize', PlotProps.Text.LegendSize, 'FontName', PlotProps.Text.FontName)
set(gca, 'FontSize', PlotProps.Text.LegendSize)
end
