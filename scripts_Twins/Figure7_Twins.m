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
CacheFolder = Parameters.Paths.Cache;
ResultsFolder = Parameters.Paths.Results;

load(fullfile(CacheFolder, 'TwinData.mat'), ...
    'MetadataStruct', 'PeriodicTopographies', 'Spectra', ...
    'FrequenciesPeriodic', 'Chanlocs', 'BandLabels', 'ScoringLabels', 'ScoringIndexes')

Colors      = {chART.color_picker(1, '', 'green'), chART.color_picker(1, '', 'purple')};
Labels      = {'Monozygotic', 'Dizygotic'};
ShortLabels = {'MZ (identical)', 'DZ (fraternal)'};

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)', 'Amplitude (pp)', 'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',      'Amplitude',      'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';


%%% Pair indices for example panels (1-indexed into MZ or DZ pair lists)
ExampleIdxs = {[1 2 3 4 5], [1 2 3 4 5]};   % 5 pairs shown in panel B
TopoIdxs    = {[1 2 3],     [1 2 3]};        % 3 pairs for topography panels C, D
nExPairs    = numel(ExampleIdxs{1});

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
    plot_twin_scatter(Measures{MeasureIdx}, SizeVariable, ZygIdxs, MetadataStruct, ...
        Colors, Labels, MeasureTitles{MeasureIdx}, 'Twin 1', MeasureLabels{MeasureIdx}, PlotProps)
end


%%% B) REM spectra: 5 MZ (top row) + 5 DZ (bottom row) example pairs

SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 3], true, 'B', PlotProps);
axis off
MiniGrid = [2, nExPairs];

for TwinIdx = 1:2
    for ExIdx = 1:nExPairs
        PairIdx = ZygIdxs{TwinIdx}(ExampleIdxs{TwinIdx}(ExIdx));
        chART.sub_figure(MiniGrid, [TwinIdx, ExIdx], [], '', PlotProps, SpaceB, false);
        plot_spectra_pair(PairIdx, Spectra, FrequenciesPeriodic, Colors{TwinIdx}, PlotProps)
        if ExIdx == 1
            chART.plot.vertical_text(ShortLabels{TwinIdx}, .3, .5, PlotProps)
            ylabel('Periodic power (pp)')
            if TwinIdx == 2
                xlabel('Frequency (Hz)')
            end
        end
        set(gca, 'FontSize', PlotProps.Text.LegendSize)
    end
end


%%% C-D) Topographies: 3 example pairs per zygosity (2 rows x 3 cols)

Grid = [3 2];
MiniGrid = [2 3];
PanelLetters = {'C', 'D'};

for TwinIdx = 1:2
    Space = chART.sub_plot([], Grid, [3, TwinIdx], [], true, PanelLetters{TwinIdx}, PlotProps); axis off
    Space = chART.sub_plot([], Grid, [3, TwinIdx], [], false, '', PlotProps); axis off
    plot_topo_pairs(ZygIdxs{TwinIdx}(TopoIdxs{TwinIdx}), PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)
end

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
    TwinIdx = 1 + (PairIdx > nMZ);
    RowIdx = AllIdxs(PairIdx);

    chART.sub_figure([nRows, nCols], [Row, Col], [], '', PlotPropsSuppl, Space, false);
    plot_spectra_pair(RowIdx, Spectra, FrequenciesPeriodic, Colors{TwinIdx}, PlotPropsSuppl)

    if RowIdx == 24   % triplet: add third sibling at row 25
        Spec3 = squeeze(Spectra(25, 1, :));
        if ~all(isnan(Spec3))
            hold on
            plot(FrequenciesPeriodic, Spec3, '-.', 'Color', Colors{TwinIdx}, 'LineWidth', 1)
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

nTopoRows = max(numel(ZygIdxs{1}), numel(ZygIdxs{2}));

PlotPropsSuppl.Axes.xPadding = 2;
PlotPropsSuppl.Axes.yPadding = 2;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width nTopoRows * 3 + 4])
Space = chART.sub_plot([], [1, 1], [1, 1], [], false, '', PlotPropsSuppl);
axis off

ColLabels = {'MZ Twin 1', 'MZ Twin 2', 'DZ Twin 1', 'DZ Twin 2'};

for TwinIdx = 1:2
    for RowIdx = 1:numel(ZygIdxs{TwinIdx})
        PairIdx = ZygIdxs{TwinIdx}(RowIdx);
        for MemberIdx = 1:2
            ColIdx = (TwinIdx - 1) * 2 + MemberIdx;
            T = squeeze(PeriodicTopographies(PairIdx, MemberIdx, :, REMStageIdx, IotaBandIdx));

            chART.sub_figure([nTopoRows, 4], [RowIdx, ColIdx], [], '', PlotPropsSuppl, Space, false);
            if ~all(isnan(T))
                chART.plot.eeglab_topoplot(T, Chanlocs, [], [], '', 'Linear', PlotPropsSuppl);
            else
                axis off
            end

            if RowIdx == 1
                title(ColLabels{ColIdx})
            end

            RecName = MetadataStruct.(['Twin', num2str(MemberIdx)]).File{PairIdx};
            chART.plot.topo_corner_text(RecName, PlotPropsSuppl)
        end
    end
end

chART.save_figure('SupplFig_TwinTopographies.svg', ResultsFolder, PlotPropsSuppl)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function plot_twin_scatter(Measure, SizeVariable, MetadataStruct, Colors, Labels, Title, XLabel, YLabel, PlotProps)

for ZygIdx = 1:2
    Indexes = MetadataStruct.Twin1.Zygosity==ZygIdx;
    Data1 = MetadataStruct.Twin1.(Measure)(Indexes);
      Data2 = MetadataStruct.Twin2.(Measure)(Indexes);
      Size = mean([MetadataStruct.Twin1.(SizeVariable), MetadataStruct.Twin2.(SizeVariable)], 2, 'omitnan');
    scatter(Data1, Data2, Size, Colors(ZygIdx, :), 'filled', 'MarkerFaceAlpha',0.75)

end



% r = zeros(1, 2);
% Sizes = cell(1, 2);
% Data = cell(2, 2);  % Data{TwinIdx, MemberIdx}
% for TwinIdx = 1:2
%     Idxs = ZygIdxs{TwinIdx};
%     for MemberIdx = 1:2
%         Data{TwinIdx, MemberIdx} = MetadataStruct.(['Twin', num2str(MemberIdx)]).(Measure)(Idxs);
%     end
%     r(TwinIdx) = corr(Data{TwinIdx, 1}, Data{TwinIdx, 2}, 'Rows', 'pairwise');
%     amp = MetadataStruct.Twin1.(SizeVariable)(Idxs); amp(isnan(amp)) = 0;
%     Sizes{TwinIdx} = 50 * (mat2gray(amp, [0, 2]) + 0.1);
% end
% AllVals = vertcat(Data{:});
% Lims = [min(AllVals, [], 'omitnan'), max(AllVals, [], 'omitnan')];
% hold on
% plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
% for TwinIdx = 2:-1:1
%     scatter(Data{TwinIdx, 1}, Data{TwinIdx, 2}, Sizes{TwinIdx}, 'filled', ...
%         'MarkerFaceColor', Colors{TwinIdx}, 'MarkerFaceAlpha', .75)
% end
% chART.set_axis_properties(PlotProps)
% xlim(Lims); ylim(Lims)
% title(Title)
% xlabel(XLabel)
% ylabel(YLabel)
% LegendLabels = arrayfun(@(i) [Labels{i}, ' (R=', num2str(round(r(i), 2)), ')'], [2 1], 'UniformOutput', false);
% legend(LegendLabels, 'Location', 'northwest')
% set(legend, 'itemtokensize', [10 10])
end


function plot_spectra_pair(PairIdx, Spectra, FrequenciesPeriodic, Color, PlotProps)
LineStyles = {'-', '--'};
hold on
for MemberIdx = 1:2
    Spec = squeeze(Spectra(PairIdx, MemberIdx, :));
    if ~all(isnan(Spec))
        plot(FrequenciesPeriodic, Spec, LineStyles{MemberIdx}, 'Color', Color, 'LineWidth', 1.5)
    end
end
chART.set_axis_properties(PlotProps)
xlim([3 45])
end


function plot_topo_pairs(PairIdxs, PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)
for ExIdx = 1:numel(PairIdxs)
    PairIdx = PairIdxs(ExIdx);
    AllT = squeeze(PeriodicTopographies(PairIdx, :, :, REMStageIdx, IotaBandIdx));
    MaxVal = max(AllT(~isnan(AllT)), [], 'omitnan');
    CLim = []; if ~isempty(MaxVal) && ~isnan(MaxVal); CLim = [0, MaxVal]; end

    for MemberIdx = 1:2
        T = squeeze(PeriodicTopographies(PairIdx, MemberIdx, :, REMStageIdx, IotaBandIdx));
        chART.sub_figure(MiniGrid, [MemberIdx, ExIdx], [], '', PlotProps, Space, false);
        if ~all(isnan(T))
            chART.plot.eeglab_topoplot(T, Chanlocs, [], CLim, '', 'Linear', PlotProps);
        end
    end
end
end
