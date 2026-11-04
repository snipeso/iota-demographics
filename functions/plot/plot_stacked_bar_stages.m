function plot_stacked_bar_stages(StageFrom, EpochLength, Direction, ScoringLabels, PlotProps, Normalization)
arguments
    StageFrom
    EpochLength
    Direction = 'both'
    ScoringLabels = {'N3', 'N2', 'N1', 'W', 'R'}
    PlotProps = []
    Normalization = 'count'
end
% StageFrom is a P x Epoch x Stage matrix.

nEpochs = size(StageFrom, 2);

switch Direction
    case 'both'
        StartTime = -nEpochs*EpochLength/120;
        EndTime = nEpochs*EpochLength/120;
        xLabels = linspace(StartTime + EpochLength/120, EndTime - EpochLength/120, nEpochs);
    case 'before'
        xLabels = (-nEpochs+1:0)*EpochLength/60;
    case 'after'
        xLabels = (0:nEpochs-1)*EpochLength/60;
    otherwise
        error('wrong direction for plot_stacked_bar_stages.m')
end

ValidRows = squeeze(any(any(~isnan(StageFrom), 2), 3));
StageFrom = StageFrom(ValidRows, :, :);
if isempty(StageFrom)
    axis off
    return
end

StageSummary = squeeze(mean(StageFrom, 1, 'omitnan'));
if strcmpi(Normalization, 'proportion')
    StageSummary = 100 * StageSummary;
else
    StageSummary = StageSummary * size(StageFrom, 1);
end

Bars = bar(xLabels, StageSummary, 'stacked', 'BarWidth', 1);
Colors = oscip.plot.get_stage_colors(-3:1);

for idxBar = 1:numel(Bars)
    Bars(idxBar).EdgeColor = 'none';
    Bars(idxBar).FaceColor = Colors(idxBar, :);
    Bars(idxBar).DisplayName = ScoringLabels{idxBar};
end

box off
xlabel('Time (min)');
if strcmpi(Normalization, 'proportion')
    ylabel('%');
else
    ylabel('# epochs');
end

if ~isempty(PlotProps)
    chART.set_axis_properties(PlotProps)
end

xlim([xLabels(1), xLabels(end)])
end
