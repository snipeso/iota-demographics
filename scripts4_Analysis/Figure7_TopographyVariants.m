clear
clc
close all


Parameters = analysisParameters();
Paths = Parameters.Paths;

CacheDir = Paths.Cache;

load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels', ...
    'ScoringLabels', 'Chanlocs',  'CustomTopographies') % Try, might need to do custom, but then problem of multipeaks

load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual', 'ExampleIndexes')

%%% identify the most common topography types
MetadataUnique = unique_metadata(MetadataManual);
Types = tabulate(MetadataUnique.TopoType);
Types([1, end], :) = []; % remove all the 0s (no iota peak) and all the 10s (undefined peak)
Types(Types(:, 3)< 1, :) = []; % remove rare types
Types = sortrows(Types, 2, 'descend');
nExamples = size(Types, 1);

MetadataMain = MetadataUnique(ismember(MetadataUnique.TopoType, Types(:, 1)), :);

TypeColors = {chART.color_picker(1, '', 'red'); ... % frontal left (and bilateral)
    chART.color_picker(1, '', 'blue'); ... % frontal right (and front unilateral)
    chART.color_picker(1, '', 'green'); ... % central
    chART.color_picker(1, '', 'purple'); ... % parietal left (and quadripolar) 
    chART.color_picker(1, '', 'orange')}; % parietal right (and unilaterl)


%%
IotaIndex = 5;
REMIndex = 5;

Grid = [3 nExamples];

Titles = {["Frontal"; "Bilateral"], [ "Frontal"; "Unilateral"], ["Frontal"; "Central"], ["Quadripolar"], ["Parietal", "Unilateral"]};

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding=30;
PlotProps.Axes.yPadding = 30;
PlotProps.Colorbar.Location = 'southoutside';
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width, 20])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps); axis off
for ExampleIdx = 1:nExamples

    Example = CustomTopographies(ExampleIndexes(Types(ExampleIdx, 1)), :, REMIndex, IotaIndex);
    chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Example, Chanlocs, [], [], '', 'Linear', PlotProps);
        chART.plot.topo_corner_text([num2str(round(Types(ExampleIdx, 3))) '%'], PlotProps)
    title(Titles{ExampleIdx})
    CLim = clim;

        chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps); axis off
    Ax2 = chART.plot.pretty_colorbar('Linear', CLim, 'pp', PlotProps);
    Ax2.Units = 'centimeters';
    Ax2.Position(2) = Ax2.Position(2)-.6;
end

%%% B: age distriution by type
PlotProps.Axes.xPadding=20;

chART.sub_plot([], Grid, [2 1], [], true, 'B', PlotProps);

TypeCodes = Types(:, 1);
OtherIdx = nExamples + 1;
NoPeakIdx = nExamples + 2;

[Found, TopoTypeClass] = ismember(MetadataUnique.TopoType, TypeCodes);
TopoTypeClass = double(TopoTypeClass);
TopoTypeClass(~Found & MetadataUnique.TopoType ~= 0) = OtherIdx;
TopoTypeClass(MetadataUnique.TopoType == 0) = NoPeakIdx;
MetadataUnique.TopoTypeClass = TopoTypeClass;

ClassLabels = cellfun(@(t) char(strjoin(string(t), ' ')), Titles, 'UniformOutput', false);
ClassLabels = [ClassLabels, {'Other', 'No peak'}];
ColorMat = [vertcat(TypeColors{:}); chART.color_picker(1, '', 'yellow'); .9 .9 .9];

stacked_bars_by_age(MetadataUnique, 'TopoTypeClass', ClassLabels, ColorMat, PlotProps, Parameters.AgeBins);
clc
legend off



%%% C: properties of topo categories
chART.sub_plot([], Grid, [2 2], [], true, 'C', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakAmplitude_Iota', Types(:,1), ClassLabels(1:end-2), TypeColors, PlotProps, Parameters.Stats)
ylabel('Peak amplitude (pp)')

chART.sub_plot([], Grid, [2 3], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakFrequency_Iota', Types(:,1), ClassLabels(1:end-2), TypeColors, PlotProps, Parameters.Stats)
ylabel('Peak frequency (Hz)')

chART.sub_plot([], Grid, [2 4], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakBandwidth_Iota', Types(:,1), ClassLabels(1:end-2), TypeColors, PlotProps, Parameters.Stats)
ylabel('Peak bandwidth (Hz)')


%%% D: proportion of peaks by category with 1 or 2 (or more) iota peaks

chART.sub_plot([], Grid, [2 5], [], true, 'D', PlotProps);
plot_npeaks_stack(MetadataMain, 'TopoType', 'nPeaks', Types(:,1), ClassLabels(1:end-2), TypeColors, PlotProps)


function plot_npeaks_stack(Table, CategoryColumn, NPeaksColumn, Categories, Labels, Colors, PlotProps)
% Per-category stacked bar (2-peak segment in normal color at bottom,
% 1-peak segment in pale color on top). Legend uses one category's colors.
if iscell(Colors)
    ColorMat = vertcat(Colors{:});
else
    ColorMat = Colors;
end
PaleColors = chART.utils.pale_colors(ColorMat, 0.4);

nCats = numel(Categories);
Pct = zeros(nCats, 2);
for CatIdx = 1:nCats
    Rows = Table.(CategoryColumn) == Categories(CatIdx);
    nTotal = nnz(Rows);
    if nTotal == 0; continue; end
    Pct(CatIdx, 1) = 100 * nnz(Rows & Table.(NPeaksColumn) >= 2) / nTotal;
    Pct(CatIdx, 2) = 100 * nnz(Rows & Table.(NPeaksColumn) == 0) / nTotal;
end

Bars = bar(1:nCats, Pct, 'stacked', 'EdgeColor', 'none');
    chART.set_axis_properties(PlotProps)
Bars(1).FaceColor = 'flat';
Bars(1).CData = ColorMat;
Bars(2).FaceColor = 'flat';
Bars(2).CData = PaleColors;

hold on
hLeg(1) = patch(NaN, NaN, ColorMat(1, :), 'EdgeColor', 'none');
hLeg(2) = patch(NaN, NaN, PaleColors(1, :), 'EdgeColor', 'none');
legend(hLeg, {'2 peaks', '1 peak'}, 'Location', 'best')
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

xlim([.5, nCats + .5])
ylim([0 100])
xticks(1:nCats)
xticklabels(Labels)
yticks([0 25 50 75 100])
ylabel('%')


box off
end
