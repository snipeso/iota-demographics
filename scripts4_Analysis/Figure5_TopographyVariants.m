clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters


Parameters = analysisParameters();
Paths = Parameters.Paths;

CacheDir = Paths.Cache;
MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
AmplitudeThreshold = Parameters.AmplitudeThreshold;


nExamples = 5;

TypeTitles = {["Frontal"; "Bilateral"],  [ "Frontal"; "Unilateral"], ["Frontal"; "Midline"], ...
    ["Parietal"; "Bilateral"], ["Parietal"; "Unilateral"],  ["Quadripolar"], ["Pentapolar"], ...
    ["Tripolar", "Up point"], ["Tripolar", "Down point"], ["Unclear"]};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prep dara

load(fullfile(CacheDir, 'Topographies.mat'), 'BandLabels','Chanlocs',  'CustomTopographies') % Try, might need to do custom, but then problem of multipeaks

Chanlocs122 = Chanlocs;
load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual', 'ExampleIndexes')

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'AllPeriodicSpectra', 'FrequenciesPeriodic', 'Chanlocs')

Chanlocs90 = Chanlocs;

%%% identify the most common topography types (filtered: only recordings
%%% with R iota amplitude above threshold drive type proportions)
[~, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(MetadataManual, 'Sessions');
Types = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
Types(ismember(Types(:, 1), [0 10]), :) = []; % remove 0 (no iota peak) and 10 (undefined peak)
Types(Types(:, 3)< 1, :) = []; % remove rare types
Types = sortrows(Types, 2, 'descend');

 disp(['Max lowest peak of removed types: ', num2str(ceil(Types(nExamples+1, 3))), '%'])

Types = Types(1:nExamples, :);

% remap any non-main, non-zero TopoType to 11 ("Other") so downstream panels
% can treat it as a single category. Applied to the full unique table so
% panel B's bar chart shows every category, including "No peak".
OtherCode = 11;
MetadataUnique.TopoType(~ismember(MetadataUnique.TopoType, Types(:,1)) & MetadataUnique.TopoType ~= 0) = OtherCode;
MetadataUniqueMain = MetadataUnique(MetadataUnique.TopoType ~= 0, :);

% Recompute the percentages shown on panel A relative to the full dataset
% (above-threshold filter is only used to select which types are "common").
FullTypes = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
for ExampleIdx = 1:size(Types, 1)
    Match = FullTypes(:, 1) == Types(ExampleIdx, 1);
    Types(ExampleIdx, 2:3) = FullTypes(Match, 2:3);
end

% Shared categories / colors / labels for panels B (all 7), C and D (drop last).
TypeCodes = [Types(:,1); OtherCode; 0];

TypeColors = [chART.color_picker(nExamples+1);        % main
    [.9 .9 .9]];                                         % No peak

%%
IotaIndex = 5;
REMIndex = 5;

Grid = [4 nExamples];

% Pull labels straight from TypeTitles using the TopoType code, so they stay
% aligned with the frequency-sorted Types; append Other + No peak to match TypeCodes.
Titles = [reshape(TypeTitles(Types(:, 1)), 1, []), {"Other"}, {"No peak"}];

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 25;
PlotProps.Axes.xPadding=30;
PlotProps.Axes.yPadding = 30;
PlotProps.Colorbar.Location = 'southoutside';
figure('Units','centimeters','Position',[0 0 PlotProps.Figure.Width, 26]);
chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps); axis off
for ExampleIdx = 1:nExamples

    Example = CustomTopographies(ExampleIndexes(Types(ExampleIdx, 1)), :, REMIndex, IotaIndex);
    chART.sub_plot([], Grid, [1, ExampleIdx], [], false, '', PlotProps);
    chART.plot.eeglab_topoplot(Example, Chanlocs122, [], [], '', 'Linear', PlotProps);
        chART.plot.topo_corner_text([num2str(round(Types(ExampleIdx, 3))) '%'], PlotProps)
    title(Titles{ExampleIdx}, 'Color', TypeColors(ExampleIdx, :));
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

stacked_bars_by_age(MetadataUnique, MetadataUnique.TopoTypeClass, ClassLabels, TypeColors, PlotProps, Parameters.AgeBins);
clc
legend off


%%% C: properties of topo categories

chART.sub_plot([], Grid, [2 2], [], true, 'C', PlotProps);
plot_swarms(MetadataUniqueMain, 'TopoType', 'R_PeakFrequency_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1, :), PlotProps, Parameters.Stats)
ylabel('Peak frequency (Hz)');

chART.sub_plot([], Grid, [2 3], [], true, '', PlotProps);
plot_swarms(MetadataUniqueMain, 'TopoType', 'R_PeakAmplitude_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1, :), PlotProps, Parameters.Stats)
ylabel('Peak amplitude (pp)');


chART.sub_plot([], Grid, [2 4], [], true, '', PlotProps);
plot_swarms(MetadataUniqueMain, 'TopoType', 'R_PeakBandwidth_Iota', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1, :), PlotProps, Parameters.Stats)
ylabel('Peak bandwidth (Hz)');


%%% D: proportion of peaks by category with 1 or 2 (or more) iota peaks

chART.sub_plot([], Grid, [2 5], [], true, 'D', PlotProps);
plot_npeaks_stack(MetadataUniqueMain, 'TopoType', 'nPeaks', TypeCodes(1:end-1), ClassLabels(1:end-1), TypeColors(1:end-1, :), PlotProps)

%%% E-G (participant 1) and H-J (participant 2): two example participants
% Two-row layout: row 3 = participant 1, row 4 = participant 2.
% chART.sub_plot calls and electrode picks stay here so each row can be
% positioned and the highlight channels selected manually per participant.

Grid = [4 6];

ChannelColors = [chART.color_picker(1, '', 'red'); ...    % frontal left
    chART.color_picker(1, '', 'purple'); ...              % parietal left
    chART.color_picker(1, '', 'green'); ...               % central
    chART.color_picker(1, '', 'blue'); ...              % parietal right
    chART.color_picker(1, '', 'yellow')];                   % frontal right

% --- Participant 1 (row 3) ---
Participant1 = MetadataManual.Participant(ExampleIndexes(7));
Indexes1 = find(strcmp(MetadataManual.Participant, Participant1));
ExampleChannels1 = [28 45 72 108 123]; % manual pick, counterclockwise
HighlightNight1 = 2; % which night (1 or 2) gets the marker overlay + drives spectra & timecourse
HighlightChannels1_122 = labels2indexes(ExampleChannels1, Chanlocs122);

% Only the selected night gets non-empty highlight markers.
Highlights1 = {[], []}; Colors1 = {[], []};
Highlights1{HighlightNight1} = HighlightChannels1_122;
Colors1{HighlightNight1} = ChannelColors;


MiniGridTopo = [2 2];
MiniGridSpectra = [2 1];

OldPadding = PlotProps.Axes.yPadding;
PlotProps.Axes.yPadding = 50;
chART.sub_plot([], Grid, [4 1], [2 2], true, 'E', PlotProps); axis off
chART.sub_plot([], Grid, [3 3], [], true, 'F', PlotProps); axis off;
chART.sub_plot([], Grid, [3 4], [1, 3], true, 'G', PlotProps); axis off;
PlotProps.Axes.yPadding = 20;
PlotProps.Axes.xPadding = 10;
Shift = 0.3;

SpaceTopo = chART.sub_plot([], Grid, [4 1], [2 2], false, '', PlotProps); axis off
chART.sub_figure(MiniGridTopo, [1 1], [], '', PlotProps, SpaceTopo, false);
plot_topo_panel(Indexes1(1), CustomTopographies, Chanlocs122, REMIndex, IotaIndex, 'Night 1', Highlights1{1}, Colors1{1}, PlotProps)
chART.plot.vertical_text(["Pentapolar"; "1 peak"], .2, .5, PlotProps)
Ax = gca; Ax.Units = 'centimeters'; Ax.Position(2) = Ax.Position(2) - Shift;

chART.sub_figure(MiniGridTopo, [1 2], [], '', PlotProps, SpaceTopo, false);
plot_topo_panel(Indexes1(2), CustomTopographies, Chanlocs122, REMIndex, IotaIndex, 'Night 2', Highlights1{2}, Colors1{2}, PlotProps)
Ax = gca; Ax.Units = 'centimeters'; Ax.Position(2) = Ax.Position(2) - Shift;

SpaceSpectra = chART.sub_plot([], Grid, [4 3], [2 1], false, '', PlotProps);
chART.sub_figure(MiniGridSpectra, [1 1], [], '', PlotProps, SpaceSpectra, true); 
plot_spectra_panel(Indexes1(HighlightNight1), AllPeriodicSpectra, FrequenciesPeriodic, Chanlocs90, REMIndex, ExampleChannels1, ChannelColors, PlotProps)
xlim([20 35])
Ax = gca; Ax.Units = 'centimeters'; Ax.Position(2) = Ax.Position(2) - Shift;


SpaceTimecourse = chART.sub_plot([], Grid, [4 4], [2 3], false, '', PlotProps);
chART.sub_figure(MiniGridSpectra, [1 1], [], '', PlotProps, SpaceTimecourse, true); 
plot_timecourse_panel(MetadataManual(Indexes1(HighlightNight1), :), Paths, Parameters, REMIndex, ExampleChannels1, ChannelColors, PlotProps)
Ax = gca; Ax.Units = 'centimeters'; Ax.Position(2) = Ax.Position(2) - Shift;


% --- Participant 2 (row 4) ---
% TODO: choose a different ExampleIndexes entry and adjust ExampleChannels2.
Indexes2 = find(strcmp(MetadataManual.Participant, 'P094'));
ExampleChannels2 = [27 50 72 102 123]; % manual pick for participant 2
HighlightNight2 = 2; % which night (1 or 2) gets the marker overlay + drives spectra & timecourse
HighlightChannels2_122 = labels2indexes(ExampleChannels2, Chanlocs122);

Highlights2 = {[], []}; Colors2 = {[], []};
Highlights2{HighlightNight2} = HighlightChannels2_122;
Colors2{HighlightNight2} = ChannelColors;

chART.sub_figure(MiniGridTopo, [2 1], [], '', PlotProps, SpaceTopo, false);
plot_topo_panel(Indexes2(1), CustomTopographies, Chanlocs122, REMIndex, IotaIndex, 'Night 1', Highlights2{1}, Colors2{1}, PlotProps)
chART.plot.vertical_text(["Quadripolar"; "2 peaks"], .2, .5, PlotProps)

chART.sub_figure(MiniGridTopo, [2 2], [], '', PlotProps, SpaceTopo, false);
plot_topo_panel(Indexes2(2), CustomTopographies, Chanlocs122, REMIndex, IotaIndex, 'Night 2', Highlights2{2}, Colors2{2}, PlotProps)

chART.sub_figure(MiniGridSpectra, [2 1], [], '', PlotProps, SpaceSpectra, true); 
plot_spectra_panel(Indexes2(HighlightNight2), AllPeriodicSpectra, FrequenciesPeriodic, Chanlocs90, REMIndex, ExampleChannels2, ChannelColors, PlotProps)
ylim([-.1 .35])
xlim([25 40])

chART.sub_figure(MiniGridSpectra, [2 1], [], '', PlotProps, SpaceTimecourse, true); 
plot_timecourse_panel(MetadataManual(Indexes2(HighlightNight2), :), Paths, Parameters, REMIndex, ExampleChannels2, ChannelColors, PlotProps)


chART.save_figure('Figure5_TopoVariants.tif', MainResultsFolder, PlotProps)


%% Example Topo Consistency

figure('Units','centimeters','Position',[0 0 25 9]);
PlotPropsExample = PlotProps;
PlotPropsExample.Figure.Padding = 50;
PlotPropsExample.Axes.yPadding = 0;
Grid = [2 5];



% 1 spot
Participant1 = MetadataManual.Participant(ExampleIndexes(2));
Indexes = find(strcmp(MetadataManual.Participant, Participant1));

chART.sub_plot([], Grid, [1 1], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(2), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
title(["Frontal"; "Lateralized"]);
chART.plot.vertical_text('Night 1', .15, .5, PlotProps)

chART.sub_plot([], Grid, [2 1], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(1), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
chART.plot.vertical_text('Night 2', .15, .5, PlotProps)


% 2 spots
Indexes = find(strcmp(MetadataManual.Participant, 'P260'));

chART.sub_plot([], Grid, [1 2], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(1), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
title(["Frontal"; "Bipolar"]);

chART.sub_plot([], Grid, [2 2], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(2), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)


% 3 spots

Indexes = find(strcmp(MetadataManual.Participant, 'P046'));

chART.sub_plot([], Grid, [1 3], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(1), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
title(["Parietal"; "Lateralized"]);

chART.sub_plot([], Grid, [2 3], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(2), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)


% 4 spots
Indexes = find(strcmp(MetadataManual.Participant, 'P094'));

chART.sub_plot([], Grid, [1 4], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(1), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
title("Quadripolar");

chART.sub_plot([], Grid, [2 4], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(2), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)



% 5 spots
Participant1 = MetadataManual.Participant(ExampleIndexes(7));
Indexes = find(strcmp(MetadataManual.Participant, Participant1));

chART.sub_plot([], Grid, [1 5], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(1), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)
title('Pentapolar');

chART.sub_plot([], Grid, [2 5], [], false, '', PlotPropsExample);
chART.plot.eeglab_topoplot(squeeze(CustomTopographies(Indexes(2), :, 5, 5)), Chanlocs122, [], 'minmax', '', 'Linear', PlotPropsExample)

chART.save_figure('Figure_TopoVariants.tif', check_folder(fullfile(Paths.Results, 'Presentations')), PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% 3.3 Further heterogeneity in iota activity (Fig 6)
% Stats matching the section 3.3 paragraphs. Four sub-sections:
%   (a) Topography type proportions (Fig 6A) -- descriptive numbers
%   (b) Age effect per topography category (Fig 6B) -- logistic regression
%   (c) Peak property differences across categories (Fig 6C) -- pairwise
%       t-tests with FDR correction (matches the stars on the figure)
%   (d) Across-session topography consistency -- the explicit TODO in the
%       paper ("remained consistent across sessions (TODO)")

section_header('3.3 Further heterogeneity in iota activity (Fig 6)')


%%% (a) Topography proportions -- descriptive
fprintf('Topography type proportions (unique participants with a peak):\n');
for ExampleIdx = 1:size(Types, 1)
    TitleStr = strjoin(string(Titles{ExampleIdx}), ' ');
    fprintf('  %s: %s (Np = %s)\n', TitleStr, ...
        pct_string(Types(ExampleIdx, 3)/100), n_string(Types(ExampleIdx, 2)));
end


%%% (b) Age effect on each topography category (logistic regression)
% --- new (anchors claims like "Frontal Midline increased in prevalence
% with age" and "Quadripolar were primarily found in children").
fprintf('\nLogistic regression: P(category) ~ Age, on unique participants:\n');
for ExampleIdx = 1:size(Types, 1)
    Code = Types(ExampleIdx, 1);
    TitleStr = strjoin(string(Titles{ExampleIdx}), ' ');
    HasThis = double(MetadataUnique.TopoType == Code);
    MetadataUniqueModel = table(HasThis, MetadataUnique.Age, 'VariableNames', {'IsThis', 'Age'});
    MetadataUniqueModel(~isfinite(MetadataUniqueModel.Age), :) = [];
    GLMTopo = fitglm(MetadataUniqueModel, 'IsThis ~ Age', 'Distribution', 'binomial');
    bAge = GLMTopo.Coefficients.Estimate(strcmp(GLMTopo.Coefficients.Row, 'Age'));
    pAge = GLMTopo.Coefficients.pValue(strcmp(GLMTopo.Coefficients.Row, 'Age'));
    fprintf('  %s: OR per year of age = %s, p %s, Np = %s, Np_cases = %s\n', ...
        TitleStr, num_string(exp(bAge), 3), p_relation_string(pAge), ...
        n_string(height(MetadataUniqueModel)), n_string(sum(MetadataUniqueModel.IsThis)));
end


%%% (c) Pairwise peak property differences across topo categories
% Run unpaired t-tests per pair, apply FDR across all pairs per measure,
% emit fragments only for surviving pairs.
PairCols = {'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', 'R_PeakBandwidth_Iota'};
PairLabels = {'amplitude', 'frequency', 'bandwidth'};
TypeCodesMain = TypeCodes(1:end-1); % drop "No peak"
ClassLabelsMain = ClassLabels(1:end-1);
nCatsMain = numel(TypeCodesMain);

fprintf('\nPairwise category differences (unpaired t-tests, FDR-corrected per measure):\n');
for MeasureIdx = 1:numel(PairCols)
    DataCells = cell(1, nCatsMain);
    for CatIdx = 1:nCatsMain
        Rows = MetadataUniqueMain.TopoType == TypeCodesMain(CatIdx);
        DataCells{CatIdx} = MetadataUniqueMain.(PairCols{MeasureIdx})(Rows);
        DataCells{CatIdx} = DataCells{CatIdx}(~isnan(DataCells{CatIdx}));
    end

    PairStats = cell(nCatsMain);
    pVec = [];
    PairIndices = [];
    for ii = 1:nCatsMain-1
        for jj = ii+1:nCatsMain
            PairStats{ii, jj} = unpaired_ttest(DataCells{ii}, DataCells{jj}, Parameters.Stats);
            pVec(end+1, 1) = PairStats{ii, jj}.p; %#ok<SAGROW>
            PairIndices(end+1, :) = [ii, jj]; %#ok<SAGROW>
        end
    end

    [~, ~, ~, pFDR] = fdr_bh(pVec, Parameters.Stats.Alpha, Parameters.Stats.ttest.dep);

    fprintf('\n  Peak %s -- surviving FDR (p < %.2f):\n', ...
        PairLabels{MeasureIdx}, Parameters.Stats.Alpha);
    anyHit = false;
    for idx = 1:numel(pFDR)
        if pFDR(idx) < Parameters.Stats.Alpha
            ii = PairIndices(idx, 1); jj = PairIndices(idx, 2);
            S = PairStats{ii, jj};
            fprintf('    %s vs %s: %s (Np = %s vs %s)\n', ...
                ClassLabelsMain{ii}, ClassLabelsMain{jj}, ...
                stat_fragment(S, 'p', pFDR(idx)), ...
                n_string(S.N(2)), n_string(S.N(1)));
            anyHit = true;
        end
    end
    if ~anyHit; fprintf('    (none)\n'); end
end


%%% (d) Across-session topography consistency
% --- new (replaces "remained consistent across sessions (TODO)" in
% paper). Permutes session-2 TopoType across participants to set the
% chance baseline (same machinery as the Fig 3F bootstrap, with
% minDiff = 0 = exact categorical match).
if isempty(MetadataNight1)
    fprintf('\nNo paired-session participants in MetadataManual; skipping topo consistency.\n');
else
    Valid = ~isnan(MetadataNight1.TopoType) & ~isnan(MetadataNight2.TopoType) & ...
            MetadataNight1.TopoType ~= 0 & MetadataNight2.TopoType ~= 0;
    BootTopo = bootstrap_within_diff(MetadataNight1.TopoType(Valid), MetadataNight2.TopoType(Valid), 0);
    fprintf('\nAcross-session topography consistency (exact category match):\n');
    fprintf('  %s (%s)\n', bootstrap_within_fragment(BootTopo), sig_phrase(BootTopo.p_ge));
end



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
% Take only as many colors from the pool as there are channels â€” scatter
% requires exactly one row per point.
nChan = numel(ChannelIdxs);
Colors = Colors(1:nChan, :);
hold on
scatter(X, Y, MarkerSize, Colors, 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', 1);
end


function plot_npeaks_stack(Metadata, CategoryColumn, NPeaksColumn, Categories, Labels, Colors, PlotProps)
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
    Rows = Metadata.(CategoryColumn) == Categories(CatIdx);
    nTotal = nnz(Rows);
    if nTotal == 0; continue; end
    Pct(CatIdx, 1) = 100 * nnz(Rows & Metadata.(NPeaksColumn) >= 2) / nTotal;
    Pct(CatIdx, 2) = 100 * nnz(Rows & Metadata.(NPeaksColumn) == 0) / nTotal;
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
legend(hLeg, {'2 peaks', '1 peak'}, 'Location', 'northwest', 'FontSize', PlotProps.Text.LegendSize);
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

xlim([.5, nCats + .5])
ylim([0 100])
xticks(1:nCats)
xticklabels(Labels)
yticks([0 25 50 75 100])
ylabel('%');


box off
end


function plot_topo_panel(SessionIdx, CustomTopographies, Chanlocs, REMIndex, IotaIndex, TitleStr, HighlightChannels, ChannelColors, PlotProps)
% Plot one iota topography from CustomTopographies. If HighlightChannels is
% non-empty, overlay colored channel markers on top.
Example = CustomTopographies(SessionIdx, :, REMIndex, IotaIndex);
chART.plot.eeglab_topoplot(Example, Chanlocs, [], [], '', 'Linear', PlotProps);
if ~isempty(HighlightChannels)
    overlay_channel_markers(Chanlocs, HighlightChannels, ChannelColors, 50)
end
if ~isempty(TitleStr)
    title(TitleStr);
end
end


function plot_spectra_panel(SessionIdx, AllPeriodicSpectra, FrequenciesPeriodic, Chanlocs, REMIndex, ExampleChannels, ChannelColors, PlotProps)
% Plot every channel's periodic spectrum in pale gray, with selected
% channels highlighted in their assigned colors.
Spectra = squeeze(AllPeriodicSpectra(SessionIdx, :, REMIndex, :));
HighlightChannels = labels2indexes(ExampleChannels, Chanlocs);
hold on
plot(FrequenciesPeriodic, Spectra, 'Color', [.7 .7 .7 .2]);
for ChannelIdx = 1:numel(HighlightChannels)
    plot(FrequenciesPeriodic, Spectra(HighlightChannels(ChannelIdx), :), 'Color', ChannelColors(ChannelIdx, :), 'LineWidth', 1.5);
end
chART.set_axis_properties(PlotProps)
ylim([-.1 1.1])
ylabel('Periodc power (pp)');
xlabel('Frequency (Hz)');

Ax = gca;
Ax.Units = 'centimeters';
Ax.Position(3) = Ax.Position(3) + 0.5;
end


function plot_timecourse_panel(MetadataRow, Paths, Parameters, REMIndex, ExampleChannels, ChannelColors, PlotProps)
% Load one session's periodic power, then plot iota timecourse for the
% selected channels alongside the sleep scoring on a yyaxis-right.
SessionFile = sprintf('%s_%s_Session%d.mat', MetadataRow.Participant{1}, MetadataRow.Dataset{1}, MetadataRow.Session);
SessionPath = fullfile(Paths.Processed, 'Specparam', MetadataRow.Dataset{1}, SessionFile);
load(SessionPath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', ...
    'Artefacts', 'Time', 'ScoringLabels', 'Chanlocs')

PeriodicPowerClean = sprep.remove_artefacts(PeriodicPower, Artefacts);
CustomBandsAllStages = oscip.utils.bandtable2struct(MetadataRow, Parameters.Bands, ScoringLabels, []);
IotaBand = CustomBandsAllStages(REMIndex).Iota;
IotaMask = FrequenciesPeriodic >= IotaBand(1) & FrequenciesPeriodic <= IotaBand(2);
IotaPerChannel = squeeze(mean(PeriodicPowerClean(:, :, IotaMask), 3, 'omitnan')); % nChan x nTime
ChannelIdxs = labels2indexes(ExampleChannels, Chanlocs);

yyaxis right
hold on
ScoringColor = [.7 .7 .7 .3];
plot(Time, Scoring, 'Color', ScoringColor);
chART.set_axis_properties(PlotProps)
yticks(ScoringIndexes)
yticklabels(ScoringLabels)
set(gca, 'ycolor', ScoringColor(1:3))
ylim([-3.1 1.1])

yyaxis left
hold on
set(gca, 'YColor', 'k')
for ChIdx = 1:numel(ChannelIdxs)
    Data = IotaPerChannel(ChannelIdxs(ChIdx), :);

    TC = smoothdata(Data, 'movmedian', 30, 'omitnan');
    TC = smoothdata(TC, 'loess', 50, 'omitnan');
    TC(isnan(Data)) = nan;
    TC = fillmissing(TC, 'linear', 'maxgap', 10);
    plot(Time, TC, '-', 'LineWidth', 2, 'Color', ChannelColors(ChIdx, :));
end
axis tight
xlabel('Time (h)');
ylabel('Periodic power (pp)');
end
