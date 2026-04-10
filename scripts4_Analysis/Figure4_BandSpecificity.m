clear
clc
close all



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Channels = Parameters.Channels;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Figure 4

CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata')

PlotProps = Parameters.PlotProps.Manuscript;

figure('Units','centimeters','Position',[0 0 24 20])

Grid = [3 3];

%%% example spectra
File = 'P083_BMSSL_Session1.mat';
YLim = [-.07 1];
Parts = split(extractBefore(File, '.mat'), '_');

Filepath = fullfile(Paths.Processed, "Specparam", Parts{2}, File);
load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time', 'ScoringLabels')
PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);

RowIdx = strcmp(Metadata.Participant, Parts{1}) & Metadata.Session==str2double(extractAfter(Parts{3}, 'Session'));
Bands = Parameters.Bands;
CustomBands_AllStages = oscip.utils.bandtable2struct(Metadata(RowIdx, :), Bands, ScoringLabels, []);
CustomBands = struct();
CustomBands.Theta = CustomBands_AllStages(5).Theta; % REM theta
CustomBands.Sigma = CustomBands_AllStages(2).Sigma; % N2 sigma
CustomBands.Beta = CustomBands_AllStages(5).Beta; % R beta
CustomBands.Iota = CustomBands_AllStages(5).Iota; % R beta


%%% A) spectra
StagePower = oscip.average.stages(PeriodicPower, Scoring, ScoringIndexes,  10);
StagePower = squeeze(mean(StagePower(labels2indexes(Channels.coreEEG, Chanlocs), :, :), 1, 'omitnan'));



chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on

BandLabels = fieldnames(CustomBands);
Colors = select_band_colors(BandLabels);
for BandIdx = 1:numel(BandLabels)
    Range = CustomBands.(BandLabels{BandIdx});
    patch([Range(1), Range(2), Range(2), Range(1)], ...
        [YLim(1), YLim(1), YLim(2), YLim(2)], Colors(BandIdx, :), ...
        'EdgeColor', 'none', 'FaceAlpha', .1, 'HandleVisibility', 'off');
end

plot_spectra_sessions(StagePower, FrequenciesPeriodic, ScoringLabels, ScoringIndexes, PlotProps)
ylim(YLim)
xlim(Parameters.FOOOF.FrequencyRange)

%%% B) time course of bands
BandPower = band_timecourses(PeriodicPower, FrequenciesPeriodic, Chanlocs, CustomBands, Channels); % NB currently the channels are based on REM peaks TOFIX

Space = chART.sub_plot([], Grid, [1 2], [1 2], true, 'B', PlotProps);


yyaxis right
hold on
ScoringColor = [.7 .7 .7];
plot(Time, Scoring, 'Color',[ScoringColor, .3])
chART.set_axis_properties(PlotProps)
yticks(ScoringIndexes)
yticklabels(ScoringLabels)
set(gca, 'ycolor', ScoringColor)
ylim([-3.1 1.1])
yyaxis left
set(gca, 'YColor', 'k')
BandLabels = fieldnames(CustomBands);

hold on
for BandIdx = 1:numel(BandLabels)
    Band = smoothdata(BandPower(BandIdx, :), 'movmedian', 30, 'omitnan');
    Band = smoothdata(Band, 'loess', 50, 'omitnan');
    plot(Time, Band,'-', 'LineWidth',2, 'Color', Colors(BandIdx, :));
end
legend(BandLabels)
set(legend, 'itemtokensize', [10 10], 'location', 'northwest')
Grid = [2 2];
axis tight
ylim(YLim)
xlabel('Time (h)')
ylabel('Periodic power (pp)')


%%% C: Power v Periodic Power v peak amplitude


BandLabels = {'Theta', 'Alpha', 'Sigma', 'Beta', 'Iota'};
nBands  = numel(BandLabels);
Grid = [3 nBands];
PlotProps.Axes.xPadding= 5;
Colors = flip(select_band_colors(BandLabels, 3));

Legend = {'Power', 'Periodic power', 'Peak amplitude'};

for BandIdx = 1:nBands


    Band = BandLabels{BandIdx};
    Power = zscore(Metadata{:, append(ScoringLabels, ['_Power_', Band])}, 0, 2);
    PeriodicPower = zscore(Metadata{:, append(ScoringLabels, ['_PeriodicPower_', Band])}, 0, 2);

    PeriodicPeak = Metadata{:, append(ScoringLabels, ['_PeakAmplitude_', Band])};
    PeriodicPeak(isnan(PeriodicPeak)) = 0;
    PeriodicPeak = zscore(PeriodicPeak, 0, 2);


    if BandIdx == 1
        Letter = 'C';
    else
        Letter = '';
    end

    Data = cat(3, Power, PeriodicPower, PeriodicPeak);

    chART.sub_plot([], Grid, [2 BandIdx], [], true, Letter, PlotProps);
    chART.plot.average_rows(Data, ScoringLabels, Legend, 'IQ', PlotProps, Colors(:, :, BandIdx))
    title(Band)
    if BandIdx ~=1
        legend off
    else
                ylabel('z-scores')
        set(legend, 'itemtokensize', [10 10], 'location', 'south')
    end
    ylim([-2 2])
end



%%% D: correlations with REM duration

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'TransitionsIntoREM', 'TransitionsOutofREM', ...
    'StagesIntoREM', 'StagesOutofREM', ...
    'OutofREMTransitionsByBout', 'OutofREMTransitionMetadata', ...
    'OutofREMStagesByBout', ...
    'TransitionTime', 'Metadata', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'TargetEpochLength')

SplitBandwidthValue = Parameters.SplitBandwidthValue;

Metadata.Indexes = transpose(1:size(Metadata, 1));
OutofREMTransitionMetadata.Indexes = transpose(1:size(OutofREMTransitionMetadata, 1));
Metadata.Bandwidth = Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue;



% ignore these bands to tighten graphics
RMBands = ismember(BandLabels, {'Delta', 'Alpha', 'Gamma'}); % don't bother with these bands
BandLabels(RMBands) = [];
TransitionsOutofREM(:, RMBands, :) = [];
TransitionsIntoREM(:, RMBands, :) = [];
OutofREMTransitionsByBout(:, RMBands, :) = [];

nBands = numel(BandLabels);

TransitionTimeMinutes = TransitionTime/60;

% nan all transitions that have a peak below threshold
for BandIdx = 1:nBands
    BandName = BandLabels{BandIdx};
    MetadataRM = Metadata.Indexes(Metadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    OutofREMAmplitudeRM = OutofREMTransitionMetadata.Indexes(OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold);
    TransitionsOutofREM(MetadataRM, BandIdx, :) = nan;
    TransitionsIntoREM(MetadataRM, BandIdx, :) = nan;
    OutofREMTransitionsByBout(OutofREMAmplitudeRM, BandIdx, :) = nan;
end


[TransitionsIntoREM, ~, ~] = average_by_metadata(TransitionsIntoREM, Metadata, 'Participant');
[TransitionsOutofREM, Metadata, ~] = average_by_metadata(TransitionsOutofREM, Metadata, 'Participant');


OutofREMTransitionMetadata.Bandwidth = OutofREMTransitionMetadata.R_PeakBandwidth_Iota > SplitBandwidthValue;
SmoothEpochs = 10;
TransitionsIntoREM = movmean(TransitionsIntoREM, SmoothEpochs, 3, 'omitnan');
TransitionsOutofREM = movmean(TransitionsOutofREM, SmoothEpochs, 3, 'omitnan');
OutofREMTransitionsByBout = movmean(OutofREMTransitionsByBout, SmoothEpochs, 3, 'omitnan');

% average within participant also across sessions

%%% plot
Grid = [3 3];
chART.sub_plot([], Grid, [3, 1], [], true, 'D', PlotProps);
YLim = [-1.2 1];
BandColors = select_band_colors(BandLabels)
hold on
for BandIdx = 1:nBands
    Data = squeeze(TransitionsIntoREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(YLim)
ylabel('z-scored power')
xlabel('Time (min)')
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM onset')
legend('Location', 'southeast')
set(legend, 'ItemTokenSize', [10 10])

chART.sub_plot([], Grid, [3, 2], [], true, '', PlotProps);
hold on
for BandIdx = 1:nBands
    Data = squeeze(TransitionsOutofREM(:, BandIdx, :));
    if isvector(Data)
        Data = reshape(Data, 1, []);
    end
    ValidRows = any(~isnan(Data), 2);
    Data = Data(ValidRows, :);
    if ~isempty(Data)
        plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', BandColors(BandIdx, :), 'LineWidth', 2, 'DisplayName', BandLabels{BandIdx})
    end
end
chART.set_axis_properties(PlotProps)
xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])
ylim(YLim)
plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
title('REM offset')
xlabel('Time (min)')


Space = chART.sub_plot([], Grid, [3, 3], [], false, '', PlotProps);

MiniGrid = [2 2];
chART.sub_figure(MiniGrid, [1, 1], [], '', PlotProps, Space, true)






%% Suppl Figure 4-1 transitions split by % REM 


% create categories for Post-REM
PostREMCategoryLabels = {'0%', '<50%', '50-80%', '90-100%'};
OutofREMTransitionMetadata.PostREMCategory = ones(size(OutofREMTransitionMetadata, 1), 1);
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>0 & OutofREMTransitionMetadata.PostWindowREMPercent<=50) = 2;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>50 & OutofREMTransitionMetadata.PostWindowREMPercent<=80) = 3;
OutofREMTransitionMetadata.PostREMCategory(OutofREMTransitionMetadata.PostWindowREMPercent>80) = 4;

BandwidthLabels = {'Narrow-band', 'Broad-band'};


figure('Units','centimeters', 'Position',[0 0 12 25])
Grid = [numel(BandLabels), 2];
PostREMColors = select_band_colors(BandLabels, numel(PostREMCategoryLabels)+1);
for BandIdx = 1:numel(BandLabels)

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
                plot(TransitionTimeMinutes, mean(Data, 1, 'omitnan'), 'Color', PostREMColors(BinIdx, :, BandIdx), 'LineWidth', 2, 'DisplayName', PostREMCategoryLabels{BinIdx})
            end
        end
        chART.set_axis_properties(PlotProps)
        xlim([TransitionTimeMinutes(1), TransitionTimeMinutes(end)])

        if BandIdx ==1
            title(BandwidthLabels{GroupIdx})
        end
        if GroupIdx == 1
            chART.plot.vertical_text(BandLabels{BandIdx}, .3, .5, PlotProps)
        end
        if BandIdx == 1 && GroupIdx == 2
            legend('Location', 'northwest')
            set(legend, 'ItemTokenSize', [10 10])
        end
        if BandIdx == numel(BandLabels)
            xlabel('Time (min)')
        end
        plot([0 0], ylim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off')
    end
end


chART.save_figure('TransitionsOutofREM_ByBandwidthAndREM.svg', ResultsFolder, PlotProps)
