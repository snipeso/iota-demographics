
Parameters = analysisParameters();

PlotProps = Parameters.PlotProps.Manuscript;

Destination = 'D:\Dropbox\Research\Publications and Presentations\Sleep\Presentations\25-12-16 paris sleep onset\Figures';

%%
close all
Onsets = [0 0 0 0 0 0 0 0 -1 -1 -2 -2 -2 -2 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 1 1;
          0 0 0 0 0 0 0 0 -1 -1 -2 -2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -1 -1 -2 -2 -2 -3 -3 -3 -3 -3;
          0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -1 -1 -2 -2 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3 -3;
          0 0 0 -1 0 0 -1 -1 0 0 0 0 -1 0 0 -1 0 -1 0 0 -1 -1 -1 0 -1 -1 -1 -2 -2 -2 -3 -3 -2 -2 -1 -1 -2 -3 -3 -3 -3;
    ];
Labels = {'Nice', 'FalseStart', 'Late', 'Flickering'};

for Idx  =1:size(Onsets, 1)
figure('Units','centimeters','Position', [0 0 6 4])
plot(Onsets(Idx, :), 'LineWidth', 3, 'Color','k')
chART.set_axis_properties(PlotProps)
xticks([])
xlabel('Time')
yticks(-3:1)
yticklabels({'N3', 'N2', 'N1', 'W', 'R'})
xlim([0, size(Onsets, 2)])
ylim([-3 1])
box off

chART.save_figure(['FakeSO_', Labels{Idx}, '.svg'], Destination, PlotProps)
end


%%
Paths = Parameters.Paths;

load(fullfile(Paths.Processed, "Specparam/", "BMS/", 'P054_BMS_Session2.mat'), ...
    'SmoothPower', 'Frequencies', 'Artefacts', 'Scoring', 'Time', 'Exponents', 'Chanlocs', 'ScoringIndexes', 'ScoringLabels') %'P223_EPISL_Session1'

% load(fullfile(Paths.Processed, "Specparam/", "EPISL/", 'P223_EPISL_Session1.mat'), ...
%     'SmoothPower', 'Frequencies', 'Artefacts', 'Scoring', 'Time', 'Exponents', 'Chanlocs', 'ScoringIndexes', 'ScoringLabels') %'P223_EPISL_Session1'

Channels = labels2indexes(Parameters.Channels.MainEEG, Chanlocs);

SmoothPower = mean(sprep.remove_artefacts(SmoothPower, Artefacts), 1, 'omitnan');
StagePower = squeeze(oscip.utils.average_stages(SmoothPower, Scoring, -3:1, 10));

Exponents = mean(sprep.remove_artefacts(Exponents, Artefacts), 1, 'omitnan');

LW = 3;
Colors = chART.color_picker([1 5], '', 'blue');
figure('Units','centimeters','Position', [0 0 8 8])
chART.set_axis_properties(PlotProps)
hold on
plot(Frequencies, StagePower(5, :), 'LineWidth',LW, 'Color', chART.color_picker(1, '', 'yellow'))

plot(Frequencies, StagePower(1, :), 'LineWidth',LW, 'Color', Colors(1, :))
plot(Frequencies, StagePower(2, :), 'LineWidth',LW, 'Color', Colors(2, :))
plot(Frequencies, StagePower(3, :), 'LineWidth',LW, 'Color', Colors(3, :))
plot(Frequencies, StagePower(4, :), 'LineWidth',LW, 'Color', Colors(4, :))
xlim([1 45])
ylim([0.01 1100])
legend({'R', 'N3', 'N2', 'N1', 'W'})
set(legend, 'ItemTokenSize', [10 10])
set(gca, 'YScale','log', 'xscale', 'log')
ylabel('Power')
xlabel('Frequency (Hz)')

chART.save_figure('Stages.svg', Destination, PlotProps)

%%
YLims = [min(Exponents), max(Exponents)];
ScoringPlot = -Scoring;
ScoringPlot = (ScoringPlot - min(ScoringPlot)) ./ (max(ScoringPlot)-min(ScoringPlot)) * diff(YLims) + YLims(1);


figure('Units','centimeters', 'Position',[0 0 20 7])
hold on
 chART.set_axis_properties(PlotProps)

plot(Time, ScoringPlot, 'LineWidth',2, 'Color', [.8 .8 .8])
scatter(Time, Exponents, MarkerEdgeColor='k', MarkerEdgeAlpha=.4)
End = 240;
scatter(Time(1:End), Exponents(1:End), 50*ones(1, End), Exponents(1:End), "filled", 'MarkerFaceAlpha',.3)
% colormap(chART.utils.custom_gradient(Colors(5, :), Colors(2, :)))
colormap(flip(chART.color_picker([1 10], '', 'blue')))
xlabel('Time (h)')
axis tight
xlim([0 5])
set(gca, 'YDir', 'reverse')
ylabel('Exponents')
chART.save_figure('ExponentsBest.svg', Destination, PlotProps)




%%
 figure('Units','centimeters','Position',[0 0 12 8])
scatter(Time, Exponents, 'filled', 'MarkerFaceColor','k', 'MarkerFaceAlpha',.3)
hold on
 chART.set_axis_properties(PlotProps)
chART.save_figure('Exponents.svg', Destination, PlotProps)


%%
 figure('Units','centimeters','Position',[0 0 12 8])
 Smooth = movmean(Exponents, MinEpochs, 'omitnan');
plot(Time, Smooth, 'Color',[.7 .7 .7])
 chART.set_axis_properties(PlotProps)

 NanExponents = isnan(Exponents);

Extremes = quantile(Exponents(~NanExponents), [.01 .99]);
N3Point = Extremes(1) + diff(Extremes)*.8;
Midpoint = mean(Extremes);

 Sleep = Smooth;
 Sleep(Smooth<Midpoint) = nan;
 hold on
 plot(Time, Sleep, 'Color', chART.color_picker(1, '', 'blue'), 'LineWidth',3)
box off
plot([0 Time(end)], [N3Point, N3Point], '--', 'Color', chART.color_picker(1, '', 'red'), 'LineWidth',1.5)
axis tight
chART.save_figure('SmoothExponents.svg', Destination, PlotProps)

%% (to run inside quantify_sleep_onse)

 [TradSleepOnset, ...
        SleepOnset, OnsetSpeed, ...
        WakeExponent, N3Exponent, ...
        OnsetRMSE, TransitionExponent, Trend, TimeOnset, ExponentsOnset] = ...
        oscip.detect.sleep_onset(Scoring, Exponents, Time, MinEpochs);

 %%
 figure('Units','centimeters','Position',[0 0 12 6])
scatter(Time_pad, Exponents_pad, 'MarkerEdgeColor', [.7 .7 .7])

hold on
plot(Time_pad, stat.ypred, 'LineWidth', 2, 'Color', chART.color_picker(1, '', 'blue'))
axis tight
%%
 chART.set_axis_properties(PlotProps)

chART.save_figure('Fitting.svg', Destination, PlotProps)


%%
load('F:\data_nin\Cache\PeriodicParameters.mat')
MetadataUnique = Metadata(Metadata.Session==1, :);

%%

 figure('Units','centimeters','Position',[0 0 12 6])
oscip.plot.histogram_stages(Exponents, Scoring, ScoringLabels([2 4]), ScoringIndexes([2 4]))
chART.set_axis_properties(PlotProps)
xlim([1 3])
xlabel('Exponents')
title('Single participant')
chART.save_figure('HistogramExponentsExample.svg', Destination, PlotProps)


Normalization = 'pdf';

 figure('Units','centimeters','Position',[0 0 12 6])

hold on
chART.set_axis_properties(PlotProps)

histogram(Metadata.W_Exponent, 0.5:.1:3, 'FaceColor', chART.color_picker(1, '', 'red'), 'Normalization',Normalization)
histogram(Metadata.N2_Exponent, 0.5:.1:3, 'FaceColor', chART.color_picker(1, '', 'blue'), 'Normalization',Normalization)
xlim([1 3])
xlabel('Exponents')
title(sprintf('3-70 year olds (N_r=%d)', height(Metadata)))

chART.save_figure('HistogramExponentsAll.svg', Destination, PlotProps)


%% proper model

load(fullfile(Paths.Processed, "Specparam/", "BMS/", 'P054_BMS_Session2.mat'), ...
   'Artefacts', 'Scoring', 'Time', 'Exponents', 'Chanlocs') %'P223_EPISL_Session1'

Exponents = mean(sprep.remove_artefacts(Exponents, Artefacts), 1, 'omitnan');

MinEpochs = 10;
 [TradSleepOnset, ...
        SleepOnset, OnsetSpeed, ...
        WakeExponent, N3Exponent, ...
        OnsetRMSE, TransitionExponent, Trend, TimeOnset, ExponentsOnset] = ...
        oscip.detect.sleep_onset(Scoring, Exponents, Time, MinEpochs);
  
 figure('Units','centimeters','Position',[0 0 13 8])
 chART.set_axis_properties(PlotProps)
    oscip.plot.sleep_onset(Exponents, Scoring, Time, TimeOnset, Trend, ExponentsOnset, ...
        TradSleepOnset, SleepOnset)
    set(legend, 'itemtokensize', [15 15])
xlim([0 2])
chART.save_figure('ExampleProper.svg', Destination, PlotProps)


clc
disp(['TradSO= ', num2str(TradSleepOnset*60)])
disp(['SO=', num2str(SleepOnset*60)])
disp(['SSpeed=', num2str(OnsetSpeed)])
disp(['Depth=', num2str(N3Exponent-WakeExponent)])
disp(['Noise= ', num2str(OnsetRMSE)])



%% proper model late SO
load(fullfile(Paths.Processed, "Specparam/", "ercp/", 'ercp1208_ercp_Session1.mat'), ...
   'Artefacts', 'Scoring', 'Time', 'Exponents', 'Chanlocs')

Exponents = mean(sprep.remove_artefacts(Exponents, Artefacts), 1, 'omitnan');

MinEpochs = 10;
 [TradSleepOnset, ...
        SleepOnset, OnsetSpeed, ...
        WakeExponent, N3Exponent, ...
        OnsetRMSE, TransitionExponent, Trend, TimeOnset, ExponentsOnset] = ...
        oscip.detect.sleep_onset(Scoring, Exponents, Time, MinEpochs);
  
 figure('Units','centimeters','Position',[0 0 13 8])
 chART.set_axis_properties(PlotProps)
    oscip.plot.sleep_onset(Exponents, Scoring, Time, TimeOnset, Trend, ExponentsOnset, ...
        TradSleepOnset, SleepOnset)
    set(legend, 'itemtokensize', [15 15])
xlim([0 2])
legend off
chART.save_figure('ExampleLatest.svg', Destination, PlotProps)


clc
disp(['TradSO= ', num2str(TradSleepOnset*60)])
disp(['SO=', num2str(SleepOnset*60)])
disp(['SSpeed=', num2str(OnsetSpeed)])
disp(['Depth=', num2str(N3Exponent-WakeExponent)])
disp(['Noise= ', num2str(OnsetRMSE)])



%% proper model

load(fullfile(Paths.Processed, "Specparam/", "ercp/", 'ercp1150_ercp_Session1.mat'), ...
   'Artefacts', 'Scoring', 'Time', 'Exponents', 'Chanlocs')

Exponents = mean(sprep.remove_artefacts(Exponents, Artefacts), 1, 'omitnan');

MinEpochs = 10;
 [TradSleepOnset, ...
        SleepOnset, OnsetSpeed, ...
        WakeExponent, N3Exponent, ...
        OnsetRMSE, TransitionExponent, Trend, TimeOnset, ExponentsOnset] = ...
        oscip.detect.sleep_onset(Scoring, Exponents, Time, MinEpochs);
  
 figure('Units','centimeters','Position',[0 0 13 8])
 chART.set_axis_properties(PlotProps)
    oscip.plot.sleep_onset(Exponents, Scoring, Time, TimeOnset, Trend, ExponentsOnset, ...
        TradSleepOnset, SleepOnset)
    set(legend, 'itemtokensize', [15 15])
xlim([0 2])
chART.save_figure('ExampleBad.svg', Destination, PlotProps)


clc
disp(['TradSO= ', num2str(TradSleepOnset*60)])
disp(['SO=', num2str(SleepOnset*60)])
disp(['SSpeed=', num2str(OnsetSpeed)])
disp(['Depth=', num2str(N3Exponent-WakeExponent)])
disp(['Noise= ', num2str(OnsetRMSE)])



%%


load('F:\data_nin\Cache\SleepOnsets.mat')

%%


figure('Units','centimeters', 'Position',[0 0 8 8])
plot([0 3], [0 3], ':', 'Color',[.3 .3 .3])
hold on
scatter(Metadata.TradSleepOnset, Metadata.SleepOnset, 'filled', 'MarkerFaceColor',chART.color_picker(1), 'MarkerFaceAlpha',.2)
chART.set_axis_properties(PlotProps)
xlabel('Traditional sleep onset')
ylabel('Exponent sleep onset')
xlim([0 3])
box off
ylim([0 3])
chART.save_figure('CorrelationsTradNew.svg', Destination, PlotProps)
R = corr(Metadata.TradSleepOnset, Metadata.SleepOnset, 'rows', 'complete');
disp(['Trad SO v SO = ', num2str(R)])


R = corr(Metadata.OnsetSpeed, Metadata.SleepOnset, 'rows', 'complete');
disp(['Onset speed v SO = ', num2str(R)])

R = corr(Metadata.OnsetSpeed, Metadata.OnsetRMSE, 'rows', 'complete');
disp(['Onset speed v RMSE = ', num2str(R)])

R = corr(Metadata.SleepOnset, Metadata.OnsetRMSE, 'rows', 'complete');
disp(['SO v RMSE = ', num2str(R)])
