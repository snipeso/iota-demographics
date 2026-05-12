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



%%% C: properties of topo categories

chART.sub_plot([], Grid, [2 2], [], true, 'C', PlotProps);

plot_swarms(MetadataMain, 'TopoType', 'R_PeakAmplitude_Iota', ClassLabels(1:end-2), TypeColors, PlotProps)
% plot_swarms(Table, CategoryColumn, DataColumn, Colors, PlotProps)
% the classes (topo types) are different swarms on the x axis, each its own
% color.

chART.sub_plot([], Grid, [2 3], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakFrequency_Iota', ClassLabels(1:end-2), TypeColors, PlotProps)

chART.sub_plot([], Grid, [2 4], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakBandwidth_Iota', ClassLabels(1:end-2), TypeColors, PlotProps)



%%% D: proportion of peaks by category with 1 or 2 (or more) iota peaks
% in MatadataMain, the class is nPeaks
% CLUADETODO: make a stacked bar graph, such that each column is a topo
% type. There are 2 color types, use chART.make_pale() (look up the
% function in the chart repo), and have the pale bar be 1 peak, and the
% normal colored bar be 2 peaks. The 2 peaks should be at the bottom. make
% a function within this script for this, since its only needed here. the
% legend should only be taking one of the bars' colors. 

chART.sub_plot([], Grid, [2 4], [], true, 'D', PlotProps);
