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

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Figure 4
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
