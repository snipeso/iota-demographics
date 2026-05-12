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

%%
IotaIndex = 5;
REMIndex = 5;

Grid = [3 nExamples];

Titles = {["Frontal"; "Bilateral"], [ "Frontal"; "Unilateral"], ["Frontal"; "Central"], ["Quadripolar"], ["Parietal", "Unilateral"]};

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding=20;
PlotProps.Colorbar.Location = 'southoutside';
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width, 20])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps); axis off
for ExampleIdx = 1:nExamples

    Example = CustomTopographies(ExampleIndexes(Types(ExampleIdx, 1)), :, REMIndex, IotaIndex);
    chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Example, Chanlocs, [], [], 'pp', 'Linear', PlotProps);
    chART.plot.topo_corner_text([num2str(round(Types(ExampleIdx, 3))) '%'], PlotProps)
    title(Titles{ExampleIdx})
end

%%% B: age distriution by type