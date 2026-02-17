clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

PlotProps = Parameters.PlotProps.Manuscript;

%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'BandPeaks'));

% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')

Metadata(isnan(Metadata.N3_Power_Delta), :) = []; % TEMP until rerun, then replace with isEmpty
Metadata = fix_nin_sessions(Metadata);
% Metadata = assign_unique_session(Metadata);

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

%% distribution of iota amplitudes

clc
PlotProps = Parameters.PlotProps.Manuscript;

figure('Units','centimeters','Position',[0 0 8 7])
plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Iota', 'R', 2, PlotProps);
chART.save_figure('CumulativeREMiota.svg', ResultsFolder, PlotProps)


 %%% stacked bar plot for different ages

%%

MetadataUnique = Metadata1;
 MetadataUnique.R_PeakAmplitude_Iota(isnan( MetadataUnique.R_PeakAmplitude_Iota)) = 0;
MetadataUnique.IotaClass = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, Parameters.IotaThresholds));

% AgeBins = quantile(MetadataUnique.Age, 0:.2:1);
AgeBins = [0 12 20 30 55 80];
MetadataUnique.AgeBins = categorical(discretize(MetadataUnique.Age, AgeBins));

[counts, classNames, categoryNames] = crosstab(MetadataUnique.AgeBins, MetadataUnique.IotaClass);
rowTotals = sum(counts, 2);          % total people per class
propCounts = counts ./ rowTotals;
% propCounts = counts;

figure('Units','centimeters','Position',[0 0 5 7])

% XLabels =  string(round(AgeBins(1:end-1)+diff(AgeBins)));
AgeBins = round(AgeBins(:));
XLabels =  compose('%g–%g', AgeBins(1:end-1), AgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], Parameters.IotaBinLabels, PlotProps, flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)])))
xtickangle(90)
xlabel('Age (y)')
ylim([0 100])
ylabel('%')
legend off
chART.save_figure('IotaPeaksDistributionByAge.svg', ResultsFolder, PlotProps)

figure('Units','centimeters','Position',[0 0 7 7])

% XLabels =  string(round(AgeBins(1:end-1)+diff(AgeBins)));
AgeBins = round(AgeBins(:));
XLabels =  compose('%g–%g', AgeBins(1:end-1), AgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], Parameters.IotaBinLabels, PlotProps, flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)])))
xlim([10 11])

axis off
chART.save_figure('IotaPeaksDistributionByAge_legend.svg', ResultsFolder, PlotProps)

%% 

close all
PlotProps = Parameters.PlotProps.Manuscript;
Position = [0 0 6 6];

MetadataUnique = Metadata1;
MetadataUnique(MetadataUnique.R_PeakAmplitude_Iota<.02 | isnan(MetadataUnique.R_PeakAmplitude_Iota), :) = [];
MetadataUnique.Size = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, [-inf .2 inf]));

ColorCategory = 'Lab';
ColorCategory = 'Size';
Colors = chART.color_picker([1 numel(Parameters.IotaBinLabels)+1]);
Colors = Colors([4 1], :);

% age x frequency
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', PlotProps, ColorCategory, false, Colors, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeFrequency.svg', ResultsFolder, PlotProps)


% age x amplitude
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', PlotProps, ColorCategory, false, Colors, [3 70])
legend off
xlabel('Age')
ylabel('Amplitude')
chART.save_figure('Iota_AgeAmplitude.svg', ResultsFolder, PlotProps)


% age x bandwidth
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', PlotProps, ColorCategory, false, Colors, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeBandwidth.svg', ResultsFolder, PlotProps)


%% Mixed effects models
clc

MetadataStat = Metadata;
MetadataStat.R_PeakFrequency_Iota(MetadataStat.R_PeakAmplitude_Iota<.2) = nan;
MetadataStat.R_PeakBandwidth_Iota(MetadataStat.R_PeakAmplitude_Iota<.2) = nan;
MetadataStat.R_PeakFrequency_Beta(MetadataStat.R_PeakAmplitude_Beta<.2) = nan;
MetadataStat.R_PeakBandwidth_Beta(MetadataStat.R_PeakAmplitude_Beta<.2) = nan;

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % hack so its reference category
% make categorical (removes the interpetable names, but makes sure the
% order is correct, so that the first category is the "baseline" kind).
% Also selects the categories to be considered.
MetadataStat.Participant = categorical(MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
MetadataStat.Group = categorical(MetadataStat.Group);

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota'};
% Measures = {'R_PeakBandwidth_Beta', 'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta'};
FormulaString =  ' ~ Sex*Age*Group + (1+ Age |Participant)';


% TODO: run top down model reduction, Age*Sex*Group v Age*Sex + Age*Group + Sex*Group)
% Split into <20 and > 20, do ADHD and insomnia seperately

for MeasureIdx = 1:numel(Measures)
    formula = [Measures{MeasureIdx}, FormulaString];
    Model = fitlme(MetadataStat, formula);

    % Display the model summary
    disp('   ')
disp('   ')
    disp(['____________________ ', Measures{MeasureIdx}, ' ____________________'])
 disp_mixed_stat(Model, 'Age')
 disp_mixed_stat(Model, 'Group_ADHD')
 disp_mixed_stat(Model, 'Group_insomnia')
 disp_mixed_stat(Model, 'Sex_m')
end


%% Follow up: ADHD vs controls iota bandwdiths

[MetadataPatients, MetadataControls] = match_participants(Metadata1, strcmp(Metadata1.Group, 'ADHD'), true);          

[h, p, c, stats] = ttest2(MetadataControls.R_PeakBandwidth_Iota, MetadataPatients.R_PeakBandwidth_Iota)

%% Follow up; beta bandwidths and sex

ColorCategory = 'Sex';

Colors = chART.color_picker(2);
figure('Units','centimeters', 'Position',[0 0 7 7])
plot_scattercloud(Metadata1, 'Age', 'R_PeakBandwidth_Beta', PlotProps, ColorCategory, false, Colors, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Beta_SexBandwidth.svg', ResultsFolder, PlotProps)
%% stage harmonics

Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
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

chART.save_figure('Harmonic.svg', ResultsFolder, PlotProps)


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

