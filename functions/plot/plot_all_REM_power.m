function plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps)

YLim = [-.1 1.2];

REMIdx = 5;

Parts = split(Filepath, '\'); % this is going to break with different OS
File = Parts{end};
Dataset = Parts{end-1};
PartsFilename = split(File, '_');
Participant = PartsFilename{1};
Session = str2double(extractBetween(PartsFilename{3}, 'Session', '.'));

RowIdx = strcmp(Metadata.Dataset, Dataset) & strcmp(Metadata.Participant, Participant) & Session==Metadata.Session;
Channel = Metadata.R_PeakChannel_Iota(RowIdx, :);
Peak = Metadata.R_PeakFrequency_Iota(RowIdx, :);
Amp = Metadata.R_PeakAmplitude_Iota(RowIdx, :);


load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts', 'Frequencies')

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
EpochPowerCore = EpochPower(KeepChannels, :, :);

[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
    EpochPowerCore, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
hold on
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, REMIdx, :)), 'Color',[.7 .7 .7 .2])

if not(isnan(Channel))
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth',3)
    plot([Peak Peak], [YLim(1), Amp], 'Color','k')
end

chART.set_axis_properties(PlotProps)
xticks([10 20 30 40])
box off
ylim(YLim)
axis on
xlim(Parameters.FOOOF.FrequencyRange)
title([num2str(round(Metadata.Age(RowIdx))), ' y.o.'])
end
