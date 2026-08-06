% UNUSED: exploratory peak-detection scratch script; not part of the V2.2 analysis.
clear
clc
% close all

Stage = 5;
% Stage = 4;
Source = 'D:\Data\Twins\Processed\Specparam\';
ExcludeChannels = [20 56 22 52 29 34 44 49 59:64];
Files = oscip.list_filenames(Source, '.mat');
MinEpochs = 20;

figure('Units','normalized', 'OuterPosition',[0 0 1 1], 'Color','w')
Idx = 1;
for FileIdx = 1:numel(Files)

    File = Files{FileIdx};
    % load(fullfile(Source, File), 'EpochPower', 'Scoring', 'Artefacts', 'Frequencies', 'ScoringLabels', 'ScoringIndexes')
    load(fullfile(Source, File),  'EpochPower', 'Frequencies', 'PeriodicPower', 'Scoring', 'Artefacts', 'FrequenciesPeriodic', 'ScoringLabels', 'ScoringIndexes')

    EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    PeriodicPower(ExcludeChannels, :, :) = [];

    EpochPower(ExcludeChannels, :, :) = [];

    StagePower = oscip.utils.average_stages(EpochPower, Scoring, ScoringIndexes, MinEpochs);
    StagePower = squeeze(mean(StagePower, 1, 'omitnan'));

    StagePeriodicPower = oscip.utils.average_stages(PeriodicPower, Scoring, ScoringIndexes, MinEpochs);
    StagePeriodicPower = squeeze(mean(StagePeriodicPower, 1, 'omitnan'));

    Data = oscip.smooth_spectrum_median(StagePower(Stage, :), Frequencies, 2);
    Data = oscip.smooth_spectrum(Data, Frequencies, 2);

    AdditionalParameters = struct();
    AdditionalParameters.peak_width_limits = [0.5 20];
    AdditionalParameters.min_peak_height = .01;
    FittingFrequencyRange = [2 45];

    [Exponent, Offset, FrequenciesPeriodicShort, PeriodicPeaks, PeriodicPower] ...
        = oscip.fit_fooof_matlab(Data, Frequencies, FittingFrequencyRange, AdditionalParameters);

    subplot(5, 7, Idx)
    plot(FrequenciesPeriodic, StagePeriodicPower(Stage, :))
    hold on
    plot(FrequenciesPeriodicShort, PeriodicPower)
    if ~isempty(PeriodicPeaks)
        scatter(PeriodicPeaks(:, 1), PeriodicPeaks(:, 2), 'filled', 'MarkerFaceColor',chART.color_picker(1, '', 'yellow'))
    end
    title(extractBefore(File, '_'))

    [pks, locs, w, p] = findpeaks(PeriodicPower, FrequenciesPeriodicShort, 'MinPeakProminence', .001);


    if ~isempty(pks)
        scatter(locs, pks, 'MarkerEdgeColor','b')
    end
    axis tight

    % find iota prototype
    [pksIota, locsIota, pIota] = peaks_in_band(pks, locs, p, [25 40]);
    [~, MidFreq] = max(pIota);
    Iota = locsIota(MidFreq);

    if ~isempty(Iota)
        % MidFreq = dsearchn(locs', mean([25 40]));

        scatter(locsIota(MidFreq), pksIota(MidFreq), '+', 'MarkerEdgeColor','r', 'LineWidth',2)

        % check harmonic
        [pksH1, locsH1] = peaks_in_band(pks, locs, p, Iota/2 + [-0.25 0.25]);
        [pksH2, locsH2] = peaks_in_band(pks, locs, p, Iota/3 + [-0.25 0.25]);
        Harmonics = [pksH1, pksH2];
        LocHarmonics = [locsH1, locsH2];
        RM = Harmonics <= 2*pksIota(MidFreq);
        Harmonics(RM) = [];
        LocHarmonics(RM) = [];

        if ~isempty(Harmonics)
            scatter(LocHarmonics, Harmonics, '*', 'MarkerEdgeColor','r', 'LineWidth',1)
              scatter(locsIota(MidFreq), pksIota(MidFreq), '+', 'MarkerEdgeColor',[.5 .5 .5], 'LineWidth',2)
        end
    end
    box off

    IotaPeaks = detect_iota_peaks_by_stage(EpochPower, Frequencies, Scoring, ScoringIndexes);

    Y = ylim;
    plot([IotaPeaks(5, 1), IotaPeaks(5, 1)], [Y(1), Y(2)])

    Idx = Idx+1;
    if Idx > 5*7
        figure('Units','normalized', 'OuterPosition',[0 0 1 1], 'Color', 'w')
        Idx = 1;
    end
end

function [pks, locs, p] = peaks_in_band(pks, locs, p, Range)
rm = locs<Range(1) | locs > Range(2);
pks(rm) = [];
locs(rm) = [];
p(rm) = [];
end
