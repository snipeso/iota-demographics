%%% Here is all the figures that I made that didn't make it into the paper
%%% but I'm not psychologically ready to completely delete.


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure3_BandSpecificity

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Suppl Figure 4-1: transitions by subsequent/prior REM%

for BandIdx = 1:nTransitionBands
    BandName = TransitionBandLabels{BandIdx};

    TransitionsIntoREM(TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;
    TransitionsOutofREM(TransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;

    OutofREMTransitionsByBout(OutofREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;
    IntoREMTransitionsByBout(IntoREMTransitionMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;

    REMQuantiles(REMQuantilesMetadata.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold, BandIdx, :) = nan;

    AllCycleData.(['CustomPower_' BandName])(AllCycleData.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold) = nan;
end

IntoREMTransitionMetadata.PreREMCategory = discretize(IntoREMTransitionMetadata.PreWindowREMPercent, PrcntREMBins);
OutofREMTransitionMetadata.PostREMCategory = discretize(OutofREMTransitionMetadata.PostWindowREMPercent, PrcntREMBins);

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Axes.xPadding = 10;
PlotProps.Axes.yPadding = 5;
REMColors = select_band_colors(TransitionBandLabels, numel(PrcntREMLabels) + 1);
MiniGrid = [numel(TransitionBandLabels), 2];
YLim = [-1 1];

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 22]);

%%% Panel A: band power timecourses by prior/subsequent REM%
chART.sub_plot([], [1, 2], [1, 1], [], true, 'A', PlotProps); axis off;
SpaceA = chART.sub_plot([], [1, 2], [1, 1], [], false, '', PlotProps);

for BandIdx = 1:numel(TransitionBandLabels)

    %%% into-REM: prior REM% (column 1)
    chART.sub_figure(MiniGrid, [BandIdx, 1], [], '', PlotProps, SpaceA, true);
    hold on
    for BinIdx = numel(PrcntREMLabels):-1:1
        KeepBin = IntoREMTransitionMetadata.PreREMCategory == BinIdx;
        Data = squeeze(IntoREMTransitionsByBout(KeepBin, BandIdx, :));
        if isvector(Data); Data = reshape(Data, 1, []); end
        Data = Data(any(~isnan(Data), 2), :);
        if ~isempty(Data)
            plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), ...
                'Color', REMColors(BinIdx, :, BandIdx), 'LineWidth', 2, 'DisplayName', PrcntREMLabels{BinIdx});
        end
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTime(1), TransitionTime(end)])
    chART.plot.vertical_text(TransitionBandLabels{BandIdx}, .3, .5, PlotProps);
    if BandIdx == 1; title('Into REM'); legend('Location', 'southeast'); set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize); end
    if BandIdx == numel(TransitionBandLabels); xlabel('Time (min)'); end
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off');
    ylim(YLim)

    %%% out-of-REM: subsequent REM% (column 2)
    chART.sub_figure(MiniGrid, [BandIdx, 2], [], '', PlotProps, SpaceA, true);
    hold on
    for BinIdx = numel(PrcntREMLabels):-1:1
        KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
        Data = squeeze(OutofREMTransitionsByBout(KeepBin, BandIdx, :));
        if isvector(Data); Data = reshape(Data, 1, []); end
        Data = Data(any(~isnan(Data), 2), :);
        if ~isempty(Data)
            plot(TransitionTime, nan_masked_mean(Data, NaNThreshold), ...
                'Color', REMColors(BinIdx, :, BandIdx), 'LineWidth', 2, 'DisplayName', PrcntREMLabels{BinIdx});
        end
    end
    chART.set_axis_properties(PlotProps)
    xlim([TransitionTime(1), TransitionTime(end)])
    if BandIdx == 1; title('Out of REM'); end
    if BandIdx == numel(TransitionBandLabels); xlabel('Time (min)'); end
    plot([0 0], YLim, 'Color', [.6 .6 .6], 'LineStyle', ':', 'HandleVisibility', 'off');
    ylim(YLim)

end

%%% Panel B: stage proportions by prior/subsequent REM% bin
chART.sub_plot([], [1, 2], [1, 2], [], true, 'B', PlotProps); axis off;
SpaceB = chART.sub_plot([], [1, 2], [1, 2], [], false, '', PlotProps);
MiniGrid = [numel(PrcntREMLabels), 2];

nCategories = numel(PrcntREMLabels);


for BinIdx = 1:nCategories

    %%% into-REM stages (column 1)
    chART.sub_figure(MiniGrid, [nCategories-BinIdx+1, 1], [], '', PlotProps, SpaceB, true);
    KeepBin = IntoREMTransitionMetadata.PreREMCategory == BinIdx;
    plot_stacked_bar_stages(IntoREMStagesByBout(KeepBin, :, :), NewEpochLength, 'before', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    ylabel(PrcntREMLabels{BinIdx}, 'FontWeight','bold', 'FontSize',PlotProps.Text.TitleSize);
    if BinIdx == nCategories; title('Into REM'); legend('Location', 'northwest'); set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize); end
    if BinIdx ~=1; xlabel(''); end

    %%% out-of-REM stages (column 2)
    chART.sub_figure(MiniGrid, [nCategories-BinIdx+1, 2], [], '', PlotProps, SpaceB, true);
    KeepBin = OutofREMTransitionMetadata.PostREMCategory == BinIdx;
    plot_stacked_bar_stages(OutofREMStagesByBout(KeepBin, :, :), NewEpochLength, 'after', ScoringLabels, PlotProps, 'proportion')
    ylim([0 100])
    if BinIdx == nCategories; title('Out of REM'); end
    if BinIdx ~= numel(PrcntREMLabels); xlabel(''); end
    ylabel('');
end

chART.save_figure('SupplFigure 3-1TransitionsByREM.tif', SupplResultsFolder, PlotProps)

