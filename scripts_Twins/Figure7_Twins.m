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

ZygIdxs{1} = find(MetadataStruct.Twin1.Zygosity == 1);  % MZ (identical)
ZygIdxs{2} = find(MetadataStruct.Twin1.Zygosity == 2);  % DZ (fraternal) %CLAUDETODO remove whatever this is for
nMZ     = numel(ZygIdxs{1});
AllIdxs = [ZygIdxs{1}; ZygIdxs{2}];

Colors      = {chART.color_picker(1, '', 'green'), chART.color_picker(1, '', 'purple')};
Labels      = {'Monozygotic', 'Dizygotic'};
ShortLabels = {'MZ', 'DZ'};

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)', 'Amplitude (pp)', 'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',      'Amplitude',      'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';


%%% Pair indices for example panels (1-indexed into MZ or DZ pair lists)
ExampleIdxs = {[512 17 26 20 16], [21 25 14 8 18]};   % 5 pairs shown in panel B % CLAUDETODO: make the selection of color rely on the Metadata zyogzicity, just as a sanity check that I selected the appropriate pairs. CLAUDETODO: make the selection of pairs be based on the rows in MetadataStruct.TwinX, and not whatever weird split you do. 
TopoIdxs    = {[12 17 26],     [14 21 3]};        % 3 pairs for topography panels C, D
nExPairs    = numel(ExampleIdxs{1});

IotaBandIdx = find(strcmp(BandLabels, 'Iota'));
REMStageIdx = find(ScoringIndexes == 1);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Main Figure

Grid = [3 4];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 20;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 23])


%%% A) stacked bar: twin pairs with both / one / neither iota peak

chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
plot_iota_peak_prevalence(MetadataStruct, ZygIdxs, Colors, ShortLabels, PlotProps)


%%% B) Iota peak properties: twin 1 vs twin 2

for MeasureIdx = 1:numel(Measures)
    Letter = ''; if MeasureIdx == 1; Letter = 'B'; end
    chART.sub_plot([], Grid, [1, MeasureIdx+1], [], true, Letter, PlotProps);
    plot_twin_scatter(Measures{MeasureIdx}, SizeVariable, MetadataStruct, ...
        Colors, Labels, MeasureTitles{MeasureIdx}, 'Twin 1', 'Twin 2', PlotProps)
end


%%% C) REM spectra: 5 MZ (top row) + 5 DZ (bottom row) example pairs

SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 3], true, 'C', PlotProps);
axis off
MiniGrid = [2, nExPairs];

for TwinIdx = 1:2
    for ExIdx = 1:nExPairs
        PairIdx = ZygIdxs{TwinIdx}(ExampleIdxs{TwinIdx}(ExIdx));
        chART.sub_figure(MiniGrid, [TwinIdx, ExIdx], [], '', PlotProps, SpaceB, false);
        plot_spectra_pair(PairIdx, Spectra, FrequenciesPeriodic, Colors{TwinIdx}, PlotProps)
        if ExIdx == 1
            chART.plot.vertical_text(ShortLabels{TwinIdx}, .3, .5, PlotProps)
        
            if TwinIdx == 2
                    ylabel('Periodic power (pp)')
                xlabel('Frequency (Hz)')
            end
        end
        set(gca, 'FontSize', PlotProps.Text.LegendSize)
    end
end


%%% C-D) Topographies: 3 example pairs per zygosity (2 rows x 3 cols)

MiniGrid = [2 3];
PanelLetters = {'D', 'E'};

for TwinIdx = 1:2
    Space = chART.sub_plot([], Grid, [3, TwinIdx], [1, 2], true, PanelLetters{TwinIdx}, PlotProps); axis off
    Space = chART.sub_plot([], Grid, [3, TwinIdx], [1, 2], false, '', PlotProps); axis off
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

    chART.sub_figure([nRows, nCols], [Row, Col], [], '', PlotPropsSuppl, Space, true);
    plot_spectra_pair(RowIdx, Spectra, FrequenciesPeriodic, Colors{TwinIdx}, PlotPropsSuppl)
title(RowIdx)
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

            % if RowIdx == 1
            %     title(ColLabels{ColIdx})
            % end
            title(PairIdx)

            RecName = MetadataStruct.(['Twin', num2str(MemberIdx)]).File{PairIdx};
            chART.plot.topo_corner_text(RecName, PlotPropsSuppl)
        end
    end
end

chART.save_figure('SupplFig_TwinTopographies.svg', ResultsFolder, PlotPropsSuppl)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions


function plot_iota_peak_prevalence(MetadataStruct, ZygIdxs, Colors, ShortLabels, PlotProps)

GrayColor = [.5 .5 .5];

hold on
for ZygIdx = 1:2
    Idxs = ZygIdxs{ZygIdx};
    T1HasPeak = ~isnan(MetadataStruct.Twin1.R_PeakFrequency_Iota(Idxs));
    T2HasPeak = ~isnan(MetadataStruct.Twin2.R_PeakFrequency_Iota(Idxs));

    nBoth    = nnz(T1HasPeak & T2HasPeak);
    nOne     = nnz(xor(T1HasPeak, T2HasPeak));
    nNeither = nnz(~T1HasPeak & ~T2HasPeak);

    LightColor = chART.utils.pale_colors(Colors{ZygIdx}, 0.8);
    BarColors  = [Colors{ZygIdx}; LightColor;GrayColor];

    Labels = {}; if ZygIdx == 1; Labels = {'Both', 'Neither', 'One only'}; end
    Bars = chART.plot.stacked_bars([nBoth,  nNeither, nOne], ZygIdx, [], Labels, PlotProps, BarColors);

    if ZygIdx == 2
        for k = 1:numel(Bars); Bars(k).HandleVisibility = 'off'; end
    end
end

xticks(1:2)
xticklabels(ShortLabels)
ylabel('# twin pairs')
set(legend, 'ItemTokenSize', [10 10], 'Location', 'northeast')
end


function plot_twin_scatter(Measure, SizeVariable, MetadataStruct, Colors, Labels, Title, XLabel, YLabel, PlotProps)


AnyNans = isnan(MetadataStruct.Twin1.(Measure)) | isnan(MetadataStruct.Twin2.(Measure));

MetadataStruct.Twin1(AnyNans, :) = [];
MetadataStruct.Twin2(AnyNans, :) = [];

hold on
Lims = [min( [MetadataStruct.Twin1.(Measure);  MetadataStruct.Twin2.(Measure)]), ...
    max( [MetadataStruct.Twin1.(Measure);  MetadataStruct.Twin2.(Measure)])];
plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
xlim(Lims)
ylim(Lims)
for ZygIdx = 1:2
    Indexes = MetadataStruct.Twin1.Zygosity == ZygIdx;
    Data1 = MetadataStruct.Twin1.(Measure)(Indexes);
    Data2 = MetadataStruct.Twin2.(Measure)(Indexes);
    [r, p] = corr(Data1, Data2, 'Rows', 'pairwise');
    Amp1 = MetadataStruct.Twin1.(SizeVariable)(Indexes);
    Amp2 = MetadataStruct.Twin2.(SizeVariable)(Indexes);
    AvgAmp = mean([Amp1(:), Amp2(:)], 2, 'omitnan');
    AvgAmp(isnan(AvgAmp)) = 0;
    Size = 50 * (mat2gray(AvgAmp, [0, 2]) + 0.1);

    scatter(Data1, Data2, Size, 'filled', ...
        'MarkerFaceColor', Colors{ZygIdx}, 'MarkerFaceAlpha', .75, 'DisplayName', [Labels{ZygIdx}, ' (R=', num2str(round(r, 2)), ')']) % CLAUDETODO: add p value, with p < .001 if thats the case. Don't inlcude 0 in front of the period
end
legend
chART.set_axis_properties(PlotProps)

title(Title)
xlabel(XLabel)
ylabel(YLabel)

set(legend, 'Location', 'northwest')
set(legend, 'ItemTokenSize', [10 10],  'Location', 'northwest')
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
