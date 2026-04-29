% Figure 7: Twin iota peak reliability.
% A: twin 1 vs twin 2 scatter (frequency, amplitude, bandwidth).
% B: REM periodic spectra for 5 selected MZ and 5 DZ example pairs.
% C: REM iota topographies for 3 example MZ pairs (2 x 3 grid).
% D: REM iota topographies for 3 example DZ pairs (2 x 3 grid).
% Supplementary: REM periodic spectra and topographies for all twin pairs.
% Inputs: TwinData.mat (from Analysis1_Twins)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = twinParameters();
ResultsFolder = Parameters.Paths.Results;

load(fullfile(ResultsFolder, 'TwinData.mat'), ...
    'MetadataStruct', 'PeriodicTopographies', 'Spectra', ...
    'FrequenciesPeriodic', 'Chanlocs', 'BandLabels', 'ScoringLabels', 'ScoringIndexes')

MZColor = chART.color_picker(1, '', 'green');    % identical (monozygotic) twins
DZColor = chART.color_picker(1, '', 'purple');   % fraternal (dizygotic) twins

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)', 'Amplitude (pp)', 'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',      'Amplitude',      'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';

%%% MZ/DZ pair indices
Metadata1 = MetadataStruct.Twin1;
Metadata2 = MetadataStruct.Twin2;
MZRows = Metadata1.Zygosity == 1;
MZ1 = Metadata1(MZRows, :);
MZ2 = Metadata2(MZRows, :);
DZRows = Metadata1.Zygosity == 2;
DZ1 = Metadata1(DZRows, :);
DZ2 = Metadata2(DZRows, :);
MZIdxs = find(MZRows);
DZIdxs = find(DZRows);
nMZ = numel(MZIdxs);
AllIdxs = [MZIdxs; DZIdxs];
AllIdxs(AllIdxs == 25) = [];

%%% Pair indices for example panels (1-indexed into MZ or DZ pair lists)
ExampleMZIdx = [1 2 3 4 5];   % 5 MZ pairs shown in panel B
ExampleDZIdx = [1 2 3 4 5];   % 5 DZ pairs shown in panel B
TopoMZIdx    = [1 2 3];       % 3 MZ pairs for topography panel C
TopoDZIdx    = [1 2 3];       % 3 DZ pairs for topography panel D
nExMZ = numel(ExampleMZIdx);

IotaBandIdx = find(strcmp(BandLabels, 'Iota'));
REMStageIdx = find(ScoringIndexes == 1);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Main Figure

Grid = [3 3];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 20])


%%% A) Iota peak properties: twin 1 vs twin 2

for MeasureIdx = 1:numel(Measures)
    Letter = ''; if MeasureIdx == 1; Letter = 'A'; end
    chART.sub_plot([], Grid, [1, MeasureIdx], [], true, Letter, PlotProps);
    plot_twin_scatter(MZ1.(Measures{MeasureIdx}), MZ2.(Measures{MeasureIdx}), ...
        DZ1.(Measures{MeasureIdx}), DZ2.(Measures{MeasureIdx}), ...
        MZ1.(SizeVariable), DZ1.(SizeVariable), MZColor, DZColor, ...
        MeasureTitles{MeasureIdx}, 'Twin 1', MeasureLabels{MeasureIdx}, PlotProps)
end


%%% B) REM spectra: 5 MZ (top row) + 5 DZ (bottom row) example pairs

SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 3], true, 'B', PlotProps);
axis off
MiniGrid = [2, nExMZ];

for ExIdx = 1:nExMZ

    % MZ pair
    chART.sub_figure(MiniGrid, [1, ExIdx], [], '', PlotProps, SpaceB, false);
    plot_spectra_pair(MZIdxs(ExampleMZIdx(ExIdx)), Spectra, FrequenciesPeriodic, MZColor, PlotProps)
    if ExIdx == 1
        chART.plot.vertical_text('MZ (identical)', .3, .5, PlotProps)
        ylabel('Periodic power (pp)')
    end

    % DZ pair
    chART.sub_figure(MiniGrid, [2, ExIdx], [], '', PlotProps, SpaceB, false);
    plot_spectra_pair(DZIdxs(ExampleDZIdx(ExIdx)), Spectra, FrequenciesPeriodic, DZColor, PlotProps)
    if ExIdx == 1
        chART.plot.vertical_text('DZ (fraternal)', .3, .5, PlotProps)
        xlabel('Frequency (Hz)')
        ylabel('Periodic power (pp)')
    end
    set(gca, 'FontSize', PlotProps.Text.LegendSize)
end


%%% C) Topographies: 3 example MZ pairs (2 rows x 3 cols)

Grid = [3 2];
MiniGrid = [2 3];

SpaceC = chART.sub_plot([], Grid, [3 1], [], true, 'C', PlotProps); axis off
SpaceC = chART.sub_plot([], Grid, [3 1], [], false, '', PlotProps); axis off

plot_topo_pairs(MZIdxs(TopoMZIdx), PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, SpaceC, PlotProps)


%%% D) Topographies: 3 example DZ pairs (2 rows x 3 cols)

SpaceD = chART.sub_plot([], Grid, [3 2], [], true, 'D', PlotProps); axis off
SpaceD = chART.sub_plot([], Grid, [3 2], [], false, '', PlotProps); axis off

plot_topo_pairs(DZIdxs(TopoDZIdx), PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, SpaceD, PlotProps)

chART.save_figure('Figure7_TwinIota.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Supplementary: all twin pair spectra

nPairs = numel(AllIdxs);
nCols  = 6;
nRows  = ceil(nPairs / nCols);

PlotPropsSuppl = PlotProps;
PlotPropsSuppl.Axes.xPadding = 3;
PlotPropsSuppl.Axes.yPadding = 3;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width nRows * 3 + 6])
Space = chART.sub_plot([], [1, 1], [1, 1], [], false, '', PlotPropsSuppl);
axis off

for PairIdx = 1:nPairs
    Row = ceil(PairIdx / nCols);
    Col = mod(PairIdx - 1, nCols) + 1;
    IsMZ = PairIdx <= nMZ;
    PairColor = MZColor * double(IsMZ) + DZColor * double(~IsMZ);
    RowIdx = AllIdxs(PairIdx);

    chART.sub_figure([nRows, nCols], [Row, Col], [], '', PlotPropsSuppl, Space, false);
    plot_spectra_pair(RowIdx, Spectra, FrequenciesPeriodic, PairColor, PlotPropsSuppl)

    if RowIdx == 24   % triplet: add third sibling at row 25
        Spec3 = squeeze(Spectra(25, 1, :));
        if ~all(isnan(Spec3))
            hold on
            plot(FrequenciesPeriodic, Spec3, '-.', 'Color', PairColor, 'LineWidth', 1)
        end
    end

    set(gca, 'XTick', [], 'YTick', [])
    if Row == nRows && Col == 1
        xlabel('Freq (Hz)')
        ylabel('Power (pp)')
        set(gca, 'XTickMode', 'auto', 'YTickMode', 'auto')
    end
end

chART.save_figure('SupplFig_TwinSpectra.svg', ResultsFolder, PlotPropsSuppl)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Supplementary: all twin pair iota topographies (nPairs x 4 grid)
% Columns: MZ Twin1 | MZ Twin2 | DZ Twin1 | DZ Twin2

nRowsMZ = numel(MZIdxs);
nRowsDZ = numel(DZIdxs);
nTopoRows = max(nRowsMZ, nRowsDZ);

PlotPropsSuppl.Axes.xPadding = 2;
PlotPropsSuppl.Axes.yPadding = 2;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width nTopoRows * 3 + 4])
Space = chART.sub_plot([], [1, 1], [1, 1], [], false, '', PlotPropsSuppl);
axis off

ColLabels = {'MZ Twin 1', 'MZ Twin 2', 'DZ Twin 1', 'DZ Twin 2'};

for RowIdx = 1:nTopoRows
    for ColIdx = 1:4
        TwinIdx = mod(ColIdx - 1, 2) + 1;
        if ColIdx <= 2
            if RowIdx > nRowsMZ; continue; end
            MatrixIdx = MZIdxs(RowIdx);
        else
            if RowIdx > nRowsDZ; continue; end
            MatrixIdx = DZIdxs(RowIdx);
        end

        T = squeeze(PeriodicTopographies(MatrixIdx, TwinIdx, :, REMStageIdx, IotaBandIdx));

        chART.sub_figure([nTopoRows, 4], [RowIdx, ColIdx], [], '', PlotPropsSuppl, Space, false);
        if ~all(isnan(T))
            chART.plot.eeglab_topoplot(T, Chanlocs, [], [], '', 'Linear', PlotPropsSuppl);
        else
            axis off
        end

        if RowIdx == 1
            title(ColLabels{ColIdx})
        end

        RecName = MetadataStruct.(['Twin', num2str(TwinIdx)]).File{MatrixIdx};
        chART.plot.topo_corner_text(RecName, PlotPropsSuppl)
    end
end

chART.save_figure('SupplFig_TwinTopographies.svg', ResultsFolder, PlotPropsSuppl)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function plot_twin_scatter(x1MZ, x2MZ, x1DZ, x2DZ, ampMZ, ampDZ, MZColor, DZColor, Title, XLabel, YLabel, PlotProps)
rMZ = corr(x1MZ, x2MZ, 'Rows', 'pairwise');
rDZ = corr(x1DZ, x2DZ, 'Rows', 'pairwise');
ampMZ(isnan(ampMZ)) = 0;
ampDZ(isnan(ampDZ)) = 0;
MZSize = 50 * (mat2gray(ampMZ, [0, 2]) + 0.1);
DZSize = 50 * (mat2gray(ampDZ, [0, 2]) + 0.1);
AllVals = [x1MZ; x2MZ; x1DZ; x2DZ];
Lims = [min(AllVals, [], 'omitnan'), max(AllVals, [], 'omitnan')];
hold on
plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
scatter(x1DZ, x2DZ, DZSize, 'filled', 'MarkerFaceColor', DZColor, 'MarkerFaceAlpha', .75)
scatter(x1MZ, x2MZ, MZSize, 'filled', 'MarkerFaceColor', MZColor, 'MarkerFaceAlpha', .75)
chART.set_axis_properties(PlotProps)
xlim(Lims); ylim(Lims)
title(Title)
xlabel(XLabel)
ylabel(YLabel)
legend({['DZ (R=', num2str(round(rDZ, 2)), ')'], ['MZ (R=', num2str(round(rMZ, 2)), ')']}, 'Location', 'northwest')
set(legend, 'itemtokensize', [10 10])
end


function plot_spectra_pair(RowIdx, Spectra, FrequenciesPeriodic, Color, PlotProps)
LineStyles = {'-', '--'};
hold on
for TwinIdx = 1:2
    Spec = squeeze(Spectra(RowIdx, TwinIdx, :));
    if ~all(isnan(Spec))
        plot(FrequenciesPeriodic, Spec, LineStyles{TwinIdx}, 'Color', Color, 'LineWidth', 1.5)
    end
end
chART.set_axis_properties(PlotProps)
xlim([3 45])
end


function plot_topo_pairs(RowIdxs, PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)
for ExIdx = 1:numel(RowIdxs)
    RowIdx = RowIdxs(ExIdx);
    T1 = squeeze(PeriodicTopographies(RowIdx, 1, :, REMStageIdx, IotaBandIdx));
    T2 = squeeze(PeriodicTopographies(RowIdx, 2, :, REMStageIdx, IotaBandIdx));
    Vals = [T1(:); T2(:)];
    CLim = [0, max(Vals(~isnan(Vals)), [], 'omitnan')];
    if isempty(CLim) || isnan(CLim(2)); CLim = []; end

    chART.sub_figure(MiniGrid, [1, ExIdx], [], '', PlotProps, Space, false);
    if ~all(isnan(T1))
        chART.plot.eeglab_topoplot(T1, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end

    chART.sub_figure(MiniGrid, [2, ExIdx], [], '', PlotProps, Space, false);
    if ~all(isnan(T2))
        chART.plot.eeglab_topoplot(T2, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end
end
end
