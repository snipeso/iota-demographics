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

Metadata(isnan(Metadata.N3_Power_Delta)|isinf(Metadata.N3_Power_Delta), :) = []; % TEMP until rerun, then replace with isEmpty
Metadata = fix_nin_sessions(Metadata);

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

MetadataUnique_OG = unique_metadata(Metadata, 'Participant');

%% distribution of iota amplitudes


PlotBands = {'W_PeakAmplitude_Alpha', 'N2_PeakAmplitude_Sigma', 'R_PeakAmplitude_Alpha', 'R_PeakAmplitude_Iota'};
Colors = {[.7 .7 .7], [.5 .5 .5], [.3 .3 .3], chART.color_picker(1, '', 'orange')};
figure('Units','centimeters','Position',[0 0 7 5])
hold on
for BandIdx = 1:numel(PlotBands)
    Amplitudes1 = Metadata.(PlotBands{BandIdx});
    Amplitudes1(isnan(Amplitudes1)) = 0; % set to 0 if no iota peak was found
    [Proportion, AmplitudeCurve] = ecdf(Amplitudes1);
    plot(AmplitudeCurve, 100*Proportion, 'Color',Colors{BandIdx}, 'LineWidth', 2)
end

chART.set_axis_properties(PlotProps)
ylabel('Cumulative percentage (%)')
ylim([0 100])
xlabel('Peak amplitude')
set(gca, 'XGrid', 'on', 'XTick', [ .2 .5 1 1.5], 'YGrid', 'on', 'Ytick', [10 30 50 70 90])
legend({'W alpha', 'N2 sigma', 'R alpha', 'R iota'}, 'Location','southeast')
set(legend, 'itemtokensize', [10 10])
chART.save_figure('CumulativePeaks.svg', ResultsFolder, PlotProps)

%% compare cumulative peak amplitudes with replicability across sessions


clc
PlotProps = Parameters.PlotProps.Manuscript;

figure('Units','centimeters','Position',[0 0 7 6])
plot_cumulative_peak_amplitudes(Metadata1, Metadata2, 'Iota', 'R', 2, PlotProps);
title('')
set(gca, 'xscale', 'log', 'XTick', [0 .04 .2 .5], 'XMinorGrid','off', 'XMinorTick','off', 'xlim', [.001 1.5])
chART.save_figure('CumulativeREMiota.svg', ResultsFolder, PlotProps)


%%% stacked bar plot for different ages


%% compare cumulative amplitudes of different oscillations

Colors = chART.color_picker([1 5], '', 'orange');

figure('Units','centimeters','Position',[0 0 6.5 6.5])
hold on
Subset = Metadata1.R_PeakAmplitude_Iota < .02;
scatter(Metadata1.R_PeakFrequency_Iota(Subset), Metadata2.R_PeakFrequency_Iota(Subset), 10, 'MarkerEdgeColor', 'none', 'MarkerFaceColor', Colors(4, :))

Subset = Metadata1.R_PeakAmplitude_Iota >= .02 & Metadata1.R_PeakAmplitude_Iota < .2;
scatter(Metadata1.R_PeakFrequency_Iota(Subset), Metadata2.R_PeakFrequency_Iota(Subset), 10, 'MarkerEdgeColor', 'none', 'MarkerFaceColor', Colors(3, :))

Subset = Metadata1.R_PeakAmplitude_Iota >= .2 & Metadata1.R_PeakAmplitude_Iota < .5;
scatter(Metadata1.R_PeakFrequency_Iota(Subset), Metadata2.R_PeakFrequency_Iota(Subset),10, 'MarkerEdgeColor', 'none', 'MarkerFaceColor', Colors(2, :))

Subset = Metadata1.R_PeakAmplitude_Iota >= .5;
scatter(Metadata1.R_PeakFrequency_Iota(Subset), Metadata2.R_PeakFrequency_Iota(Subset), 10, 'MarkerEdgeColor', 'none', 'MarkerFaceColor', Colors(1, :))
axis square
xlim([25 40])
ylim([25 40])
chART.set_axis_properties(PlotProps)
xlabel('Session 1')
ylabel('Session 2')
title('Iota center frequency')
legend(Parameters.IotaBinLabels)
set(legend, 'itemtokensize', [5 5], 'location', 'southeast')
chART.save_figure('CorrPeaks.svg', ResultsFolder, PlotProps)


%% examples
close all

Filenames = {
    'P172_BMSAdults_Session1.mat',
    'P172_BMSAdults_Session2.mat', % noise (real)
    'vici0028_vici_Session1.mat',
    'vici0028_vici_Session2.mat', % noise noise
    'P204_EPISL_Session1.mat', % microscopic
    'P204_EPISL_Session2.mat',
    'P223_EPISL_Session1.mat', % small
    'P223_EPISL_Session2.mat',
    'P278_Synhom_Session1.mat', % unambiguous
    'P278_Synhom_Session2.mat',
  
    'P188_EPISL_Session1.mat', % 21 year old thin iota
     'ercp1062_ercp_Session1.mat', % 64 year old
         'P003_ADHD_Session1.mat', % 11 year old
           'P236_Rebound_Session2.mat',  % 22 year old, fat iota
    };

ColorPalette = chART.color_picker([1, 5], '', 'orange');
Green = chART.color_picker(1, '', 'green');

Colors = [ ColorPalette(4, :);
    ColorPalette(4, :);
    ColorPalette(4, :);
    ColorPalette(4, :);
    ColorPalette(3, :);
    ColorPalette(3, :);
    ColorPalette(2, :);
    ColorPalette(2, :);
    ColorPalette(1, :);
    ColorPalette(1, :);
    Green;
    Green;
    Green;
    Green
    ];

YLim = [-.1 1.1];
for FileIdx = numel(Filenames):-1:1
    File = Filenames{FileIdx};
    Parts = split(File, '_');
    Dataset = Parts{2};

    RowIdx = strcmp(Metadata.Dataset, Dataset) & strcmp(Metadata.Participant, Parts{1}) & str2double(extractBetween(Parts{3}, 'Session', '.'))==Metadata.Session;
    Channel = Metadata.R_PeakChannel_Iota(RowIdx, :);
    Peak = Metadata.R_PeakFrequency_Iota(RowIdx, :);
    Amp = Metadata.R_PeakAmplitude_Iota(RowIdx, :);

    Filepath = fullfile(Paths.Processed, 'Specparam/', Dataset, File);
    load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts', 'Frequencies')

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
    KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
    EpochPowerCore = EpochPower(KeepChannels, :, :);
    Chanlocs = Chanlocs(KeepChannels);

    [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
        EpochPowerCore, Frequencies, Scoring, ScoringIndexes, 10, ...
        Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);


    figure('Units','centimeters','Position',[0 0 5 4])
    hold on

    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, 5, :)), 'Color',[.5 .5 .5 .4])
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, 5, :)), 'Color', [Colors(FileIdx, :), .9], 'LineWidth',3)
    plot([Peak Peak], [YLim(1), Amp], 'Color','k')

    chART.set_axis_properties(PlotProps)
    % xlabel('Frequency (Hz)')
    % ylabel('Periodic power')
    ylim(YLim)
    xticks([10 20 30 40])
    box off
    chART.save_figure(['Examples_', extractBefore(File, '.'), '.svg'], ResultsFolder, PlotProps)
end



%%

MetadataUnique = MetadataUnique_OG;

MetadataUnique.R_PeakAmplitude_Iota(isnan( MetadataUnique.R_PeakAmplitude_Iota)) = 0;
MetadataUnique.IotaClass = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, Parameters.IotaThresholds));

% AgeBins = quantile(MetadataUnique.Age, 0:.2:1);
AgeBins = [0 12 20 30 55 70.1];
MetadataUnique.AgeBins = categorical(discretize(MetadataUnique.Age, AgeBins));

[counts, classNames, categoryNames] = crosstab(MetadataUnique.AgeBins, MetadataUnique.IotaClass);
rowTotals = sum(counts, 2);          % total people per class
propCounts = counts ./ rowTotals;
% propCounts = counts;

Colors = flip(chART.color_picker([1, numel(Parameters.IotaBinLabels)], '', 'green'));
figure('Units','centimeters','Position',[0 0 6 6])

% XLabels =  string(round(AgeBins(1:end-1)+diff(AgeBins)));
AgeBins = round(AgeBins(:));
XLabels =  compose('%g–%g', AgeBins(1:end-1), AgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], Parameters.IotaBinLabels, PlotProps, Colors)
xtickangle(90)
xlabel('Age (y)')
ylim([0 100])
ylabel('%')
legend off
yticks(100*[.1  .3 .5 .7 .9])
chART.save_figure('IotaPeaksDistributionByAge.svg', ResultsFolder, PlotProps)

figure('Units','centimeters','Position',[0 0 5 5])

XLabels =  string(round(AgeBins(1:end-1)+diff(AgeBins)));
AgeBins = round(AgeBins(:));
XLabels =  compose('%g–%g', AgeBins(1:end-1), AgeBins(2:end));
chART.plot.stacked_bars(100*propCounts, XLabels, [], Parameters.IotaBinLabels, PlotProps, Colors)
xlim([10 11])

axis off
chART.save_figure('IotaPeaksDistributionByAge_legend.svg', ResultsFolder, PlotProps)

%%

close all
PlotProps = Parameters.PlotProps.Manuscript;
Position = [0 0 6 6];

MetadataUnique = MetadataUnique_OG;
% MetadataUnique(MetadataUnique.R_PeakFrequency_Iota < 27, :) = [];
MetadataUnique(MetadataUnique.R_PeakAmplitude_Iota<.02 | isnan(MetadataUnique.R_PeakAmplitude_Iota), :) = [];
MetadataUnique.Size = categorical(discretize(MetadataUnique.R_PeakAmplitude_Iota, [-inf .2 inf]));

ColorCategory = 'Lab';
ColorCategory = 'Size';
Colors = chART.color_picker([1 numel(Parameters.IotaBinLabels)+1], '', 'green');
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
ylabel('Log power')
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
MetadataStat.Participant = categorical( MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
MetadataStat.Group = categorical(MetadataStat.Group);

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota'};
% Measures = {'R_PeakBandwidth_Beta', 'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta'};
FormulaString =  ' ~ Sex * Age + Group + (1|Participant)';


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
     disp_mixed_stat(Model, 'Sex_m:Age')
end


%% Follow up: ADHD vs controls iota bandwdiths

[MetadataPatients, MetadataControls] = match_participants(MetadataUnique_OG, strcmp(MetadataUnique_OG.Group, 'ADHD'), true);          

[h, p, c, stats] = ttest2(MetadataControls.R_PeakBandwidth_Iota, MetadataPatients.R_PeakBandwidth_Iota)



%%

MU = MetadataUnique_OG(MetadataUnique_OG.R_PeakAmplitude_Iota>.2 & MetadataUnique_OG.Age < 20, :);
[MetadataPatients, MetadataControls] = match_participants(MU, strcmp(MU.Sex, 'm'), false);          

[h, p, c, stats] = ttest2(MetadataControls.R_PeakBandwidth_Iota, MetadataPatients.R_PeakBandwidth_Iota)


%% Follow up; beta bandwidths and sex

ColorCategory = 'Sex';

% MU = MetadataUnique_OG(MetadataUnique_OG.R_PeakAmplitude_Iota>.2, :);
MU = [MetadataPatients(:, 1:end-1); MetadataControls];

Colors = chART.color_picker(2);
figure('Units','centimeters', 'Position',[0 0 7 7])
plot_scattercloud(MU, 'Age', 'R_PeakBandwidth_Iota', PlotProps, ColorCategory, false, Colors, [3 70])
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
    Keep = Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota'])>.2;
    X=Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Sigma'])(Keep);
    Y = Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota'])(Keep);
    S = mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota'])(Keep), [.001 30]);
    hold on
    plot(Bands.Sigma, Bands.Sigma*2, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S, 'filled', 'MarkerFaceAlpha', .2, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    % calculate "residuals"
    % residuals = Y - X*2;
    % disp([ ScoringLabels{StageIdx}, ' <2 Hz: ' num2str(round(100*nnz(abs(residuals)<2)/numel(residuals))), '%'])

    report_within_range(X*2, Y, 'Sigma', 2, ScoringLabels{StageIdx})
end

chART.save_figure('Harmonic.svg', ResultsFolder, PlotProps)


%% correlation iota peaks
clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)-1];
figure('Units','centimeters', 'Position',[0 0 25 6]);

for StageIdx = 1:numel(ScoringIndexes)-1
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);
        Keep = Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota'])>.2;

    X =  Metadata.R_PeakFrequency_Iota(Keep);
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota'])(Keep);
    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota'])(Keep), [.01 50]);
    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S, 'filled', 'MarkerFaceAlpha', .35, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('REM iota peak (Hz)')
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



%% codex

figure('Units','centimeters', 'Position',[0 0 25 5]);

for BandIdx = 1:numel(BandLabels)


Data = Metadata{:, append(ScoringLabels, ['_PeriodicPower_', BandLabels{BandIdx}])};

chART.sub_plot([], [1 numel(BandLabels)], [1 BandIdx], [], false, '', PlotProps);
chART.plot.average_rows(Data, ScoringLabels, {}, 'IQ', PlotProps)
title(BandLabels{BandIdx})
end


%% ICC

Matrix = [Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota];

Threshold = .1;
Matrix(any(isnan(Matrix), 2) | Metadata1.R_PeakAmplitude_Iota < Threshold | Metadata2.R_PeakAmplitude_Iota < Threshold, :) = [];
% Matrix(any(isnan(Matrix), 2) | Metadata1.R_PeakAmplitude_Iota > Threshold | Metadata2.R_PeakAmplitude_Iota > Threshold, :) = [];

[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix, 'A-1', .05);

disp(['ICC: ', num2str(round(ICCValue,2)), ' [', num2str(round(LowerCI, 2)), '-', num2str(round(UpperCI, 2)), ']'])

