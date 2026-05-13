function Stats = plot_timecourse_comparison(Data1, Data2, Time, Colors, StatsReference, PlotProps, StatsP, BandLabels, DatasetLabels)
arguments
    Data1
    Data2 = []
    Time = 1:size(Data,3);
    Colors = chART.color_picker([2 size(Data,2)]);
    StatsReference = []
    PlotProps = chART.load_plot_properties({ 'Iota', 'Manuscript'});
    StatsP = []
    BandLabels cell = {}
    DatasetLabels cell = {}
end
% Plot one or two Participant x Band x Time datasets and annotate
% significance across time.

validateattributes(Time, {'numeric'}, {'vector', 'nonempty'}, mfilename, 'Time')

if ndims(Data1) ~= 3
    error('plot_timecourse_comparison:Data1Shape', ...
        'Data1 must be Participant x Band x Time.')
end

if ~isempty(Data2) && ndims(Data2) ~= 3
    error('plot_timecourse_comparison:Data2Shape', ...
        'Data2 must be Participant x Band x Time.')
end

nBands = size(Data1, 2);
nTime = size(Data1, 3);

if numel(Time) ~= nTime
    error('plot_timecourse_comparison:TimeMismatch', ...
        'Time length must match the last dimension of Data1.')
end

if ~isempty(Data2) && (size(Data2, 2) ~= nBands || size(Data2, 3) ~= nTime)
    error('plot_timecourse_comparison:SizeMismatch', ...
        'Data1 and Data2 must have matching Band and Time dimensions.')
end

if isempty(BandLabels)
    error('plot_timecourse_comparison:MissingBandLabels', ...
        'BandLabels must be provided explicitly.')
end

if numel(BandLabels) ~= nBands
    error('plot_timecourse_comparison:BandLabelMismatch', ...
        'Number of BandLabels must match the band dimension.')
end

if isempty(DatasetLabels)
    if isempty(Data2)
        DatasetLabels = {'Data'};
    else
        error('plot_timecourse_comparison:MissingDatasetLabels', ...
            'DatasetLabels must be provided when plotting two datasets.')
    end
end

if isempty(Data2)
    if numel(DatasetLabels) ~= 1
        error('plot_timecourse_comparison:DatasetLabelMismatch', ...
            'Provide one DatasetLabels entry when Data2 is empty.')
    end
else
    if numel(DatasetLabels) ~= 2
        error('plot_timecourse_comparison:DatasetLabelMismatch', ...
            'Provide two DatasetLabels entries when plotting two datasets.')
    end
end

if ndims(Colors) == 2
    Colors1 = Colors;
    Colors2 = [];
elseif ndims(Colors) == 3
    Colors1 = Colors(:, :, 1);
    if ~isempty(Data2)
        Colors2 = Colors(:, :, 2);
    else
        Colors2 = [];
    end
else
    error('plot_timecourse_comparison:ColorShape', ...
        'Colors must be Band x 3 or Band x 3 x Dataset.')
end

if size(Colors1, 1) ~= nBands || size(Colors1, 2) ~= 3
    error('plot_timecourse_comparison:ColorMismatch', ...
        'Colors for Data1 must be Band x 3.')
end

if ~isempty(Data2) && (isempty(Colors2) || size(Colors2, 1) ~= nBands || size(Colors2, 2) ~= 3)
    error('plot_timecourse_comparison:ColorMismatch', ...
        'Colors for Data2 must be Band x 3.')
end

if ~isempty(StatsReference) && (StatsReference < 1 || StatsReference > nBands)
    error('plot_timecourse_comparison:BadReference', ...
        'StatsReference must index one of the bands.')
end

Means1 = squeeze(mean(Data1, 1, 'omitnan'));
CI1 = nan([2, size(Means1)]);
Sig1 = false(nBands, nTime);

Stats = struct();
Stats.Time = Time(:)';
Stats.Reference = StatsReference;
Stats.BandLabels = BandLabels;
Stats.DatasetLabels = DatasetLabels;

if ~isempty(StatsReference) && ~isempty(StatsP)
    ReferenceData1 = squeeze(Data1(:, StatsReference, :));
    Stats.Within1 = paired_ttest(ReferenceData1, Data1, StatsP);
    Sig1 = reshape(logical(Stats.Within1.sig), nBands, nTime);
    Sig1(StatsReference, :) = false;
end

hold on
chART.plot.highlighted_segments(Means1, CI1, Time, 15, Sig1, Colors1, PlotProps)

LegendHandles = gobjects(nBands + nBands*~isempty(Data2), 1);
LegendLabels = cell(size(LegendHandles));
for BandIdx = 1:nBands
    LegendHandles(BandIdx) = plot(nan, nan, 'Color', Colors1(BandIdx, :), ...
        'LineWidth', PlotProps.Line.Width, ...
        'DisplayName', [DatasetLabels{1}, ' ', BandLabels{BandIdx}]);
    LegendLabels{BandIdx} = [DatasetLabels{1}, ' ', BandLabels{BandIdx}];
end

if ~isempty(Data2)
    Means2 = squeeze(mean(Data2, 1, 'omitnan'));
    CI2 = confidence_intervals(Data2);
    Sig2 = false(nBands, nTime);

    if ~isempty(StatsReference) && ~isempty(StatsP)
        ReferenceData2 = squeeze(Data2(:, StatsReference, :));
        Stats.Within2 = paired_ttest(ReferenceData2, Data2, StatsP);
        Sig2 = reshape(logical(Stats.Within2.sig), nBands, nTime);
        Sig2(StatsReference, :) = false;
    end

    if ~isempty(StatsP)
        Stats.Between = between_dataset_stats(Data1, Data2, StatsP);
        plot_between_dataset_significance(Time, Means1, Means2, logical(Stats.Between.sig), Colors1, PlotProps)
    end

    chART.plot.highlighted_segments(Means2, CI2, Time, 15, Sig2, Colors2, PlotProps)

    for BandIdx = 1:nBands
        LegendIndex = nBands + BandIdx;
        LegendHandles(LegendIndex) = plot(nan, nan, 'Color', Colors2(BandIdx, :), ...
            'LineWidth', PlotProps.Line.Width, ...
            'DisplayName', [DatasetLabels{2}, ' ', BandLabels{BandIdx}]);
        LegendLabels{LegendIndex} = [DatasetLabels{2}, ' ', BandLabels{BandIdx}];
    end
end

if any(Time < 0) && any(Time > 0)
    xline(0, ':', 'Color', [.6 .6 .6], 'HandleVisibility', 'off')
end

chART.set_axis_properties(PlotProps)
xlim([Time(1), Time(end)])
legend(LegendHandles, LegendLabels, 'Location', 'best')
set(legend, 'ItemTokenSize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
end


function CI = confidence_intervals(Data)
nBands = size(Data, 2);
nTime = size(Data, 3);
CI = nan(2, nBands, nTime);

for BandIdx = 1:nBands
    BandData = squeeze(Data(:, BandIdx, :));
    ValidCounts = sum(~isnan(BandData), 1);
    Means = mean(BandData, 1, 'omitnan');
    SEM = std(BandData, 0, 1, 'omitnan') ./ sqrt(ValidCounts);
    SEM(ValidCounts == 0) = nan;
    CI(1, BandIdx, :) = Means - 1.96*SEM;
    CI(2, BandIdx, :) = Means + 1.96*SEM;
end
end


function Stats = between_dataset_stats(Data1, Data2, StatsP)
nBands = size(Data1, 2);
nTime = size(Data1, 3);

Stats.t = nan(nBands, nTime);
Stats.p = nan(nBands, nTime);
Stats.p_fdr = nan(nBands, nTime);
Stats.sig = false(nBands, nTime);
Stats.df = nan(nBands, nTime);
Stats.CI = nan(nBands, nTime, 2);
Stats.mean1 = nan(nBands, nTime);
Stats.std1 = nan(nBands, nTime);
Stats.mean2 = nan(nBands, nTime);
Stats.std2 = nan(nBands, nTime);
Stats.cohenD = nan(nBands, nTime);
Stats.N = nan(2, nBands, nTime);

for BandIdx = 1:nBands
    BandStats = unpaired_ttest(squeeze(Data1(:, BandIdx, :)), squeeze(Data2(:, BandIdx, :)), StatsP);
    Stats.t(BandIdx, :) = BandStats.t';
    Stats.p(BandIdx, :) = BandStats.p';
    Stats.p_fdr(BandIdx, :) = BandStats.p_fdr';
    Stats.sig(BandIdx, :) = BandStats.sig';
    Stats.df(BandIdx, :) = BandStats.df';
    Stats.CI(BandIdx, :, :) = permute(BandStats.CI, [3 1 2]);
    Stats.mean1(BandIdx, :) = BandStats.mean1';
    Stats.std1(BandIdx, :) = BandStats.std1';
    Stats.mean2(BandIdx, :) = BandStats.mean2';
    Stats.std2(BandIdx, :) = BandStats.std2';
    Stats.cohenD(BandIdx, :) = BandStats.cohenD';
    Stats.N(:, BandIdx, :) = permute(BandStats.N, [1 3 2]);
end
end


function plot_between_dataset_significance(Time, Means1, Means2, BetweenSig, Colors, PlotProps)
nBands = size(BetweenSig, 1);
YMin = min([Means1(:); Means2(:)], [], 'omitnan');
YMax = max([Means1(:); Means2(:)], [], 'omitnan');
YRange = YMax - YMin;
if ~isfinite(YRange) || YRange == 0
    YRange = 1;
end

BaseY = YMin - 0.08*YRange;
Offsets = linspace(0, 0.06*YRange, max(nBands, 2));

for BandIdx = 1:nBands
    SigX = Time(BetweenSig(BandIdx, :));
    if isempty(SigX)
        continue
    end

    scatter(SigX, repmat(BaseY - Offsets(BandIdx), size(SigX)), ...
        PlotProps.Scatter.Size*1.5, Colors(BandIdx, :), 'filled', ...
        'MarkerFaceAlpha', .9, 'HandleVisibility', 'off')
end
end
