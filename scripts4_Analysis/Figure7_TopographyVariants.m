clear
clc
close all


Parameters = analysisParameters();
Paths = Parameters.Paths;

CacheDir = Paths.Cache;
MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
AmplitudeThreshold = Parameters.AmplitudeThreshold;


load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels','Chanlocs',  'CustomTopographies') % Try, might need to do custom, but then problem of multipeaks

Chanlocs122 = Chanlocs;
load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual', 'ExampleIndexes')

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'AllPeriodicSpectra', 'FrequenciesPeriodic', 'Chanlocs')

Chanlocs90 = Chanlocs;

%%% identify the most common topography types (filtered: only recordings
%%% with R iota amplitude above threshold drive type proportions)
MetadataUnique = unique_metadata(MetadataManual);
MetadataAboveThresh = MetadataUnique(MetadataUnique.R_PeakAmplitude_Iota > AmplitudeThreshold, :);
Types = tabulate(MetadataAboveThresh.TopoType);
Types(ismember(Types(:, 1), [0 10]), :) = []; % remove 0 (no iota peak) and 10 (undefined peak)
Types(Types(:, 3)< 1, :) = []; % remove rare types
Types = sortrows(Types, 2, 'descend');
% cap to 5 main types so it matches the hardcoded Titles / TypeColors below;
% any extras get folded into OtherCode (11) by the remap on the next block.
if size(Types, 1) > 5
    Types = Types(1:5, :);
end
nExamples = size(Types, 1);

% remap any non-main, non-zero TopoType to 11 ("Other") so downstream panels
% can treat it as a single category. Applied to the full unique table so
% panel B's bar chart shows every category, including "No peak".
OtherCode = 11;
MetadataUnique.TopoType(~ismember(MetadataUnique.TopoType, Types(:,1)) & MetadataUnique.TopoType ~= 0) = OtherCode;
MetadataMain = MetadataUnique(MetadataUnique.TopoType ~= 0 & MetadataUnique.R_PeakAmplitude_Iota > AmplitudeThreshold, :);

% Recompute the percentages shown on panel A relative to the full dataset
% (above-threshold filter is only used to select which types are "common").
FullTypes = tabulate(MetadataUnique.TopoType);
for ExampleIdx = 1:size(Types, 1)
    Match = FullTypes(:, 1) == Types(ExampleIdx, 1);
    Types(ExampleIdx, 2:3) = FullTypes(Match, 2:3);
end

% Shared categories / colors / labels for panels B (all 7), C and D (drop last).
TypeCodes = [Types(:,1); OtherCode; 0];

TypeColors = {chART.color_picker(1, '', 'red'); ...    % frontal left (and bilateral)
    chART.color_picker(1, '', 'blue'); ...               % frontal right (and front unilateral)
    chART.color_picker(1, '', 'green'); ...              % central
    chART.color_picker(1, '', 'purple'); ...             % parietal left (and quadripolar)
    chART.color_picker(1, '', 'orange'); ...             % parietal right (and unilateral)
    chART.color_picker(1, '', 'yellow'); ...             % Other
    [.9 .9 .9]};                                         % No peak


%%
IotaIndex = 5;
REMIndex = 5;

Grid = [3 nExamples];

Titles = {["Frontal"; "Bilateral"], [ "Frontal"; "Unilateral"], ["Frontal"; "Central"], ["Quadripolar"], ["Parietal", "Unilateral"], "Other", "No peak"};

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding=30;
PlotProps.Axes.yPadding = 30;
PlotProps.Colorbar.Location = 'southoutside';
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width, 20])
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps); axis off
for ExampleIdx = 1:nExamples

    Example = CustomTopographies(ExampleIndexes(Types(ExampleIdx, 1)), :, REMIndex, IotaIndex);
    chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Example, Chanlocs122, [], [], '', 'Linear', PlotProps);
        chART.plot.topo_corner_text([num2str(round(Types(ExampleIdx, 3))) '%'], PlotProps)
    title(Titles{ExampleIdx})
    CLim = clim;

        chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps); axis off
    Ax2 = chART.plot.pretty_colorbar('Linear', CLim, 'pp', PlotProps);
    Ax2.Units = 'centimeters';
    Ax2.Position(2) = Ax2.Position(2)-.6;
end

%%% B: age distriution by type
PlotProps.Axes.xPadding=15;

chART.sub_plot([], Grid, [2 1], [], true, 'B', PlotProps);

[~, MetadataUnique.TopoTypeClass] = ismember(MetadataUnique.TopoType, TypeCodes);
MetadataUnique.TopoTypeClass(MetadataUnique.TopoTypeClass == 0) = NaN;

ClassLabels = cellfun(@(t) char(strjoin(string(t), ' ')), Titles, 'UniformOutput', false);
ColorMat = vertcat(TypeColors{:});

stacked_bars_by_age(MetadataUnique, 'TopoTypeClass', ClassLabels, ColorMat, PlotProps, Parameters.AgeBins);
clc
legend off


%%% C: properties of topo categories
chART.sub_plot([], Grid, [2 2], [], true, 'C', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakAmplitude_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1), PlotProps, Parameters.Stats)
ylabel('Peak amplitude (pp)')

chART.sub_plot([], Grid, [2 3], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakFrequency_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1), PlotProps, Parameters.Stats)
ylabel('Peak frequency (Hz)')

chART.sub_plot([], Grid, [2 4], [], true, '', PlotProps);
plot_swarms(MetadataMain, 'TopoType', 'R_PeakBandwidth_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1), PlotProps, Parameters.Stats)
ylabel('Peak bandwidth (Hz)')


%%% D: proportion of peaks by category with 1 or 2 (or more) iota peaks

ExampleChannels  = [28 45, 72, 108, 123]; % counterclockwise

ChannelColors = [chART.color_picker(1, '', 'red'); ...    % frontal left 
    chART.color_picker(1, '', 'purple'); ...             % parietal left (and quadripolar)   
    chART.color_picker(1, '', 'green'); ...             % Other
    chART.color_picker(1, '', 'orange'); ...             % parietal right (and unilateral)
    chART.color_picker(1, '', 'blue')];                   % frontal right             


HighlightChannels = labels2indexes(ExampleChannels, Chanlocs122);

chART.sub_plot([], Grid, [2 5], [], true, 'D', PlotProps);
plot_npeaks_stack(MetadataMain, 'TopoType', 'nPeaks', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1), PlotProps)
ylim([0 50])

Grid = [3 6];
%%% E: example participant 2 sessions

Participant =  MetadataManual.Participant(ExampleIndexes(7));
Indexes = find(strcmp(MetadataManual.Participant, Participant));

chART.sub_plot([], Grid, [3 1], [], true, 'E', PlotProps);axis off
chART.sub_plot([], Grid, [3 1], [], false, '', PlotProps);
Example =  CustomTopographies(Indexes(1), :, REMIndex, IotaIndex);
chART.plot.eeglab_topoplot(Example, Chanlocs122, [], [], '', 'Linear', PlotProps);
title('Night 1')

chART.sub_plot([], Grid, [3 2], [], false, '', PlotProps);
Example =  CustomTopographies(Indexes(2), :, REMIndex, IotaIndex);
chART.plot.eeglab_topoplot(Example, Chanlocs122, [], [], '', 'Linear', PlotProps);
overlay_channel_markers(Chanlocs122, HighlightChannels, ChannelColors, 50)
title('Night 2')

%%% F: spectra of 5 points


Spectra = squeeze(AllPeriodicSpectra(Indexes(2), :, REMIndex, :));
HighlightChannels = labels2indexes(ExampleChannels, Chanlocs90);

chART.sub_plot([], Grid, [3 3], [], true, 'F', PlotProps);
hold on
plot(FrequenciesPeriodic, Spectra, 'Color',[.7 .7 .7 .2])
for ChannelIdx = 1:numel(HighlightChannels)
plot(FrequenciesPeriodic, Spectra(HighlightChannels(ChannelIdx), :), 'Color', ChannelColors(ChannelIdx, :), 'LineWidth',1.5)
end
chART.set_axis_properties(PlotProps)
xlim(Parameters.FOOOF.FrequencyRange)
ylim([-.1 1.1])
xlabel('Periodc power (pp)')
ylabel('Frequency (Hz)')


%%% G: timecourse of iota power for the 5 highlighted channels (session 1)
PartRow = MetadataManual(Indexes(2), :);
SessionFile = sprintf('%s_%s_Session%d.mat', PartRow.Participant{1}, PartRow.Dataset{1}, PartRow.Session);
SessionPath = fullfile(Paths.Processed, 'Specparam', PartRow.Dataset{1}, SessionFile);
load(SessionPath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', ...
    'Artefacts', 'Time', 'ScoringLabels', 'Chanlocs')

PeriodicPowerClean = sprep.remove_artefacts(PeriodicPower, Artefacts);
CustomBandsAllStages = oscip.utils.bandtable2struct(PartRow, Parameters.Bands, ScoringLabels, []);
IotaBand = CustomBandsAllStages(REMIndex).Iota;
IotaMask = FrequenciesPeriodic >= IotaBand(1) & FrequenciesPeriodic <= IotaBand(2);
IotaPerChannel = squeeze(mean(PeriodicPowerClean(:, :, IotaMask), 3, 'omitnan')); % nChan x nTime
ChannelIdxsG = labels2indexes(ExampleChannels, Chanlocs);

chART.sub_plot([], Grid, [3 4], [1, 3], true, 'G', PlotProps);

yyaxis right
hold on
ScoringColor = [.7 .7 .7 .3];
plot(Time, Scoring, 'Color', ScoringColor)
chART.set_axis_properties(PlotProps)
yticks(ScoringIndexes)
yticklabels(ScoringLabels)
set(gca, 'ycolor', ScoringColor(1:3))
ylim([-3.1 1.1])

yyaxis left
hold on
set(gca, 'YColor', 'k')
for ChIdx = 1:numel(ChannelIdxsG)
    Data = IotaPerChannel(ChannelIdxsG(ChIdx), :);
    
    TC = smoothdata(Data, 'movmedian', 30, 'omitnan');
    TC = smoothdata(TC, 'loess', 50, 'omitnan');
    TC(isnan(Data)) = nan;
    TC = fillmissing(TC, 'linear', 'maxgap', 10);
    plot(Time, TC, '-', 'LineWidth', 2, 'Color', ChannelColors(ChIdx, :))
end
axis tight
xlabel('Time (h)')
ylabel('Periodic power (pp)')

chART.save_figure('Figure7_TopoVariants.tif', MainResultsFolder, PlotProps)


function overlay_channel_markers(Chanlocs, ChannelIdxs, Colors, MarkerSize)
% Scatter colored circles (white outlines) on top of the current
% eeglab_topoplot at the positions of the given channels. Matches both the
% y-shift applied via shift_channel_locations and EEGLAB topoplot's internal
% squeezefac = rmax/plotrad scaling.
PlotRad = 0.64;              % eeglab_topoplot.m sets plotrad to 0.64
SqueezeFac = 0.5 / PlotRad;  % EEGLAB's rmax (=0.5) / plotrad

ShiftedChanlocs = chART.utils.shift_channel_locations(Chanlocs, 0.06, 'y');
Theta = -pi/180 * ([ShiftedChanlocs(ChannelIdxs).theta] - 90);
Radius = [ShiftedChanlocs(ChannelIdxs).radius];
[X, Y] = pol2cart(Theta, Radius);
X = X * SqueezeFac;
Y = Y * SqueezeFac;
hold on
scatter(X, Y, MarkerSize, Colors, 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', 1)
end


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
legend(hLeg, {'2 peaks', '1 peak'}, 'Location', 'northwest', 'FontSize', PlotProps.Text.LegendSize)
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

xlim([.5, nCats + .5])
ylim([0 100])
xticks(1:nCats)
xticklabels(Labels)
yticks([0 25 50 75 100])
ylabel('%')


box off
end
