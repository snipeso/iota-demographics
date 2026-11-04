function [Topography, Chanlocs] = plot_all_REM_power(PeriodicStagePower, FrequenciesPeriodic, Chanlocs, MetadataRow, Color, Parameters, PlotProps, REMIdx)
% Plots per-channel periodic spectra for one recording and one stage.
% PeriodicStagePower: (nChannels x nStages x nFreqs) for a single recording,
%   e.g. squeeze(AllPeriodicSpectra(RecIdx, :, :, :)).
% MetadataRow: single-row table with peak metadata (from AllStagePeaksByBand).
arguments
    PeriodicStagePower  % nChannels x nStages x nFreqs
    FrequenciesPeriodic
    Chanlocs
    MetadataRow
    Color
    Parameters
    PlotProps
    REMIdx = 5;
end

YLim = [-.1 1.2];

StageLabels = {'N3', 'N2', 'N1', 'W', 'R'};
Channel = MetadataRow.([StageLabels{REMIdx}, '_PeakChannel_Iota']);
Peak    = MetadataRow.([StageLabels{REMIdx}, '_PeakFrequency_Iota']);
Amp     = MetadataRow.([StageLabels{REMIdx}, '_PeakAmplitude_Iota']);

hold on
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, REMIdx, :)), 'Color', [.7 .7 .7 .2]);

if ~isnan(Channel)
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth', 3);
    plot([Peak Peak], [YLim(1), Amp], 'Color', 'k');
else
    IotaRange = [dsearchn(FrequenciesPeriodic', 28), dsearchn(FrequenciesPeriodic', 35)];
    [~, Channel] = max(mean(PeriodicStagePower(:, REMIdx, IotaRange(1):IotaRange(2)), 3));
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth', 3);
    [~, PeakIdx] = max(PeriodicStagePower(Channel, REMIdx, IotaRange(1):IotaRange(2)));
    Peak = FrequenciesPeriodic(IotaRange(1)+PeakIdx-1);
end

chART.set_axis_properties(PlotProps)
xticks([10 20 30 40])
box off
ylim(YLim)
axis on
xlim(Parameters.FOOOF.FrequencyRange)
title([num2str(round(MetadataRow.Age)), ' y.o.']);

Topography = squeeze(PeriodicStagePower(:, REMIdx, dsearchn(FrequenciesPeriodic', Peak)));
end
