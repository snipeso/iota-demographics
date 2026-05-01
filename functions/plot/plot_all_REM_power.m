function [Topography, Chanlocs] = plot_all_REM_power(Filepath, Metadata, Color, Parameters, PlotProps, REMIdx, CleanArtefacts)
arguments
    Filepath
    Metadata
    Color
    Parameters
    PlotProps
    REMIdx = 5;
    CleanArtefacts = true;
end

YLim = [-.1 1.2];


Parts = split(Filepath, '\'); % this is going to break with different OS
File = Parts{end};
Dataset = Parts{end-1};
PartsFilename = split(File, '_');
Participant = PartsFilename{1};
Session = str2double(extractBetween(PartsFilename{3}, 'Session', '.'));

RowIdx = strcmp(Metadata.Dataset, Dataset) & strcmp(Metadata.Participant, Participant) & Session==Metadata.Session;

StageLabels = {'N3', 'N2', 'N1', 'W', 'R'}; % bad code

Channel = Metadata.([StageLabels{REMIdx}, '_PeakChannel_Iota'])(RowIdx, :);
Peak = Metadata.([StageLabels{REMIdx}, '_PeakFrequency_Iota'])(RowIdx, :);
Amp = Metadata.([StageLabels{REMIdx}, '_PeakAmplitude_Iota'])(RowIdx, :);



load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts', 'Frequencies')

EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

if CleanArtefacts
    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
    EpochPowerCore = EpochPower(KeepChannels, :, :);
else
    EpochPowerCore = EpochPower;
end

[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
    EpochPowerCore, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);
hold on
plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(:, REMIdx, :)), 'Color',[.7 .7 .7 .2])

if not(isnan(Channel)) && CleanArtefacts
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth',3)
    plot([Peak Peak], [YLim(1), Amp], 'Color','k')
else % plot highest amplitude in iota band
IotaRange = [dsearchn(FrequenciesPeriodic', 28), dsearchn(FrequenciesPeriodic', 35)];
    [~, Channel] = max(mean(PeriodicStagePower(:, REMIdx, IotaRange(1):IotaRange(2)), 3));
    plot(FrequenciesPeriodic, squeeze(PeriodicStagePower(Channel, REMIdx, :)), 'Color', Color, 'LineWidth',3)

    [~, PeakIdx] = max(PeriodicStagePower(Channel, REMIdx, IotaRange(1):IotaRange(2)));
    Peak = FrequenciesPeriodic(IotaRange(1)+PeakIdx-1);
end

chART.set_axis_properties(PlotProps)
xticks([10 20 30 40])
box off
ylim(YLim)
axis on
xlim(Parameters.FOOOF.FrequencyRange)
title([num2str(round(Metadata.Age(RowIdx))), ' y.o.'])

%%% provide the topography
[PeriodicStagePower, ~] = oscip.compute.periodic_stage_power(...
    EpochPower, Frequencies, Scoring, ScoringIndexes, 10, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

Topography = squeeze(PeriodicStagePower(:, REMIdx, dsearchn(FrequenciesPeriodic', Peak)));
end
