function all_sleep_topos(Power, Frequencies, Scoring, ScoringIndexes, ScoringLabels, Chanlocs, Bands, PlotProps)

PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

BandPeriodic = oscip.average_power_band_by_stage(Power, Scoring, ScoringIndexes, Frequencies, Bands, 4);

BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);

nStages = numel(ScoringIndexes);

Grid = [nStages, nBands];

figure('Units','centimeters','Position',[0 0 20 16]);


for BandIdx = 1:nBands
    for StageIdx = 1:nStages
        chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);
        chART.plot.eeglab_topoplot(squeeze(BandPeriodic(:, StageIdx, BandIdx)), ...
            Chanlocs, [], [], '', 'Linear', PlotProps)
        if StageIdx==1
            title(BandLabels{BandIdx});
        end
        if BandIdx==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .15, .5, PlotProps)
        end
    end
end