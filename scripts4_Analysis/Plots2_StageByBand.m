clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;


%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'BandPeaks'));



% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Bands', 'Chanlocs')

Metadata(isnan(Metadata.N3_Power_Delta), :) = []; % TEMP until rerun, then replace with isEmpty

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

%% distribution of iota amplitudes

clc
PlotProps = Parameters.PlotProps.Manuscript;

figure('Units','centimeters','Position',[0 0 8 7])
plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Iota', 'R', 2, PlotProps);
chART.save_figure('CumulativeREMiota.svg', ResultsFolder, PlotProps)

%%
 figure('Units','centimeters','Position',[0 0 8 7])
 plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Beta', 'R', 2, PlotProps);
 chART.save_figure('CumulativeREMbeta.svg', ResultsFolder, PlotProps)


 figure('Units','centimeters','Position',[0 0 8 7])
 plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Iota', 'W', 2, PlotProps);
chART.save_figure('CumulativeWiota.svg', ResultsFolder, PlotProps)


 figure('Units','centimeters','Position',[0 0 8 7])
 plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Alpha', 'W', 0.5, PlotProps);
chART.save_figure('CumulativeWiota.svg', ResultsFolder, PlotProps)


 %%% stacked bar plot for different ages






%% stage harmonics

clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)];
figure('Units','centimeters', 'Position',[0 0 30 6]);

Colors = oscip.plot.get_stage_colors(ScoringIndexes);
for StageIdx = 1:numel(ScoringIndexes)
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);
    X=Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Sigma']);
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']);
    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota']))+.01;
    hold on
    plot(Bands.Sigma, Bands.Sigma*2, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .35, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    % calculate "residuals"
    residuals = Y - X*2;
    disp([ ScoringLabels{StageIdx}, ' <1 Hz: ' num2str(round(100*nnz(abs(residuals)<1)/numel(residuals))), '%'])
end

% chART.save_figure('Harmonic.svg', ResultsFolder, PlotProps)


%% correlation iota peaks
clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)];
figure('Units','centimeters', 'Position',[0 0 30 6]);

for StageIdx = 1:numel(ScoringIndexes)
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);
    X =  Metadata.R_PeakFrequency_Iota;
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']);
    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota']))+.01;
    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .35, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    % calculate "residuals"
    residuals = Y - X*2;
    disp([ ScoringLabels{StageIdx}, ' <1 Hz: ' num2str(round(100*nnz(abs(residuals)<1)/numel(residuals))), '%'])
end

chART.save_figure('AcrossSessions.svg', ResultsFolder, PlotProps)



%% correlation between sessions & amplitudes



PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 3];
figure('Units','centimeters', 'Position',[0 0 25 10]);
chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on
plot([25 45], [25 45], 'Color', [.5 .5 .5], 'LineWidth',1.5)
scatter(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 20, Metadata1.R_PeakAmplitude_Iota, 'filled', 'MarkerFaceAlpha', .7, 'MarkerEdgeColor',[.6 .6 .6], 'MarkerEdgeAlpha',.3)

chART.set_axis_properties(PlotProps)
% colormap(flip(parula))
PlotProps.Color.Maps.Linear = flip(PlotProps.Color.Maps.Linear);
axis square
xlabel('Session 1 peak (Hz)')
ylabel('Session 2 peak (Hz)')
% xlim(Bands.Iota)
% ylim(Bands.Iota)
xlim([25 40])
ylim([25 40])
title(['r=', num2str(round(corr(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 'rows', 'complete'), 2))])
clim([.1 .4])

chART.plot.pretty_colorbar('Linear', [.1 .4], 'Peak amplitude', PlotProps);


chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
PP = AllPeriodicPeaks(AllPeriodicPeaks.Stage==1, :);
scatter(PP.Frequency, PP.Amplitude, 'filled', 'MarkerFaceAlpha', .1, 'MarkerFaceColor',PlotProps.Color.Maps.Linear(end, :))
chART.set_axis_properties(PlotProps)
xlabel('Peak frequency (Hz)')
ylabel('Amplitude')
xlim([16 45])


chART.sub_plot([], Grid, [1 3], [], true, 'C', PlotProps);
Close = Metadata2.R_PeakFrequency_Iota < Metadata1.R_PeakFrequency_Iota+3 & Metadata2.R_PeakFrequency_Iota > Metadata1.R_PeakFrequency_Iota-3;
Small = Metadata1.R_PeakAmplitude_Iota < .1;
axis off
chART.sub_plot([], [2 3], [1 3], [], true, '', PlotProps);
histogram(Metadata1.R_PeakFrequency_Iota(Close&~Small), 24.1:1:40.1, 'EdgeColor','none', 'FaceColor',PlotProps.Color.Maps.Linear(end, :), 'FaceAlpha',.7)
hold on
histogram(Metadata1.R_PeakFrequency_Iota(~Small), 24.1:1:40.1, 'EdgeColor','k', 'FaceColor','none')
legend({'Correlated', 'Uncorrelated'})
set(legend, 'itemtokensize', [10 10])
box off
title('Real peaks (>.02)')


chART.sub_plot([], [2 3], [2 3], [], true, '', PlotProps);
histogram(Metadata1.R_PeakFrequency_Iota(Close&Small), 24.1:1:40.1, 'EdgeColor','none', 'FaceColor',PlotProps.Color.Maps.Linear(end, :), 'FaceAlpha',.7)
hold on
histogram(Metadata1.R_PeakFrequency_Iota(Small), 24.1:1:40.1, 'EdgeColor','k', 'FaceColor','none')
box off
title('Noise peaks (<.02)')

xlabel('Peak frequency (Hz)')
chART.save_figure('AmplitudeByFrequencyIota', ResultsFolder, PlotProps)

