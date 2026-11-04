function [StagePower, FrequenciesPeriodic] = plot_timecourse(Filepath, Space, PlotProps, Channels, IotaRange, PatchColor, Title, CLim, StageLabels)

PlotProps.Axes.yPadding = 5;
load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time')

PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power = squeeze(mean(PeriodicPower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));
Colors = oscip.plot.get_stage_colors(ScoringIndexes);
Grid = [5, 1];

%%% stage color bar
Pos = get(gca, 'Position');
chART.sub_figure(Grid, [1 1], [1, 1], '', PlotProps, Space, false);
PosO = get(gca, 'Position');
set(gca, "Position", [Pos(1), PosO(2), Pos(3), PosO(4)])
StageImage = nan(1, numel(Scoring));
for ScoringIdx = 1:numel(ScoringIndexes)
    StageImage(Scoring(:)' == ScoringIndexes(ScoringIdx)) = ScoringIdx;
end

StageColors = nan([size(StageImage), 3]);
for ScoringIdx = 1:numel(ScoringIndexes)
    isStage = StageImage == ScoringIdx;
    StageColors(:, isStage, :) = repmat(reshape(Colors(ScoringIdx, :), 1, 1, []), 1, nnz(isStage), 1);
end

StagePlot = imagesc(Time(:)', 1, StageColors);
chART.set_axis_properties(PlotProps)
set(StagePlot, 'AlphaData', ~isnan(StageImage))
set(gca, 'YTick', [])
axis off
xlim([Time(1), Time(end)])
if nargin >= 7
    title(Title);
end

% Compact stage key above the left edge of stage plots.
if nargin >= 9 && ~isempty(StageLabels)
    [~, StageOrder] = ismember({'W', 'N1', 'N2', 'N3', 'R'}, StageLabels);
    StageOrder = StageOrder(StageOrder > 0);
    StageKey = '';
    for LabelIdx = 1:numel(StageOrder)
        StageIdx = StageOrder(LabelIdx);
        StageKey = [StageKey, sprintf('{\\color[rgb]{%.4f,%.4f,%.4f}%s}', ...
            Colors(StageIdx, :), StageLabels{StageIdx})];
        if LabelIdx < numel(StageOrder)
            StageKey = [StageKey, '  '];
        end
    end
    text(0, 1.05, StageKey, 'Units', 'normalized', 'Interpreter', 'tex', ...
        'FontName', PlotProps.Text.FontName, 'FontSize', PlotProps.Text.LegendSize, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
        'Clipping', 'off');
end

%%% spectral hypnogram
chART.sub_figure(Grid, [5 1], [4, 1], '', PlotProps, Space, false);
PosO = get(gca, 'Position');
set(gca, "Position", [Pos(1), PosO(2), Pos(3), PosO(4)])
oscip.plot.spectral_hypnogram(Power, FrequenciesPeriodic, Time, CLim, [])
chART.set_axis_properties(PlotProps)
colormap(flip(PlotProps.Color.Maps.Monochrome))
xlabel('Time (h)');
box off
hold on
XLim = xlim;

if ~isempty(PatchColor)
    patch([XLim(1) XLim(2) XLim(2) XLim(1)], ...
        [IotaRange(1) IotaRange(1) IotaRange(2) IotaRange(2)], ...
        PatchColor, 'FaceAlpha', 0.1, 'EdgeColor', 'none', 'HandleVisibility', 'off');
end

%%% stage-average spectra (returned for overlay plots)
StagePower = oscip.average.stages(PeriodicPower, Scoring, ScoringIndexes, 10);
StagePower = squeeze(mean(StagePower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));
end
