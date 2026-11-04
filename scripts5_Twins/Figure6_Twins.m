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
ResultsFolder = check_folder(Parameters.Paths.Results);

load(fullfile(CacheFolder, 'TwinData.mat'), ...
    'MetadataStruct', 'PeriodicTopographies', 'StandardTopographies', 'Spectra', ...
    'FrequenciesPeriodic', 'Chanlocs', 'BandLabels', 'ScoringLabels', 'ScoringIndexes')



ZygIdxs{1} = find(MetadataStruct.Twin1.Zygosity == 1);  % MZ (identical)
ZygIdxs{2} = find(MetadataStruct.Twin1.Zygosity == 2);  % DZ (fraternal)
nMZ     = numel(ZygIdxs{1});
AllIdxs = [ZygIdxs{1}; ZygIdxs{2}];

Colors      = {chART.color_picker(1, '', 'purple'), chART.color_picker(1, '', 'yellow')};
Labels      = {'Monozygotic', 'Dizygotic'};
ShortLabels = {'MZ', 'DZ'};

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)', 'Amplitude (pp)', 'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',      'Amplitude',      'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';


%%% Pair indices for example panels (1-indexed into MZ or DZ pair lists)
ExampleIdxs = {[12 17 22 26 20 27], [21 25 19 14 7 18]};   % direct pair-row indices into MetadataStruct for panel C
TopoIdxs    = {[12 17 26],     [21 19 14]};        % 3 pairs for topography panels C, D
nExPairs    = numel(ExampleIdxs{1});

IotaBandIdx = find(strcmp(BandLabels, 'Iota'));
REMStageIdx = find(ScoringIndexes == 1);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Main Figure

Grid = [3 4];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 25;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 23]);


%%% A) stacked bar: twin pairs with both / one / neither iota peak

chART.sub_plot([], Grid, [1, 1], [], true, 'A', PlotProps);
plot_iota_peak_prevalence(MetadataStruct, ZygIdxs, Colors, Labels, PlotProps)
set(legend, 'location', 'southeast', 'FontSize', PlotProps.Text.LegendSize)

%%% B) Iota peak properties: twin 1 vs twin 2

for MeasureIdx = 1:numel(Measures)
    Letter = ''; if MeasureIdx == 1; Letter = 'B'; end
    chART.sub_plot([], Grid, [1, MeasureIdx+1], [], true, Letter, PlotProps);
    plot_twin_scatter(Measures{MeasureIdx}, SizeVariable, MetadataStruct, ...
        Colors, ShortLabels, MeasureTitles{MeasureIdx}, 'Twin 1', 'Twin 2', PlotProps)
end


%%% C) REM spectra: 5 MZ (top row) + 5 DZ (bottom row) example pairs

SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 4], true, 'C', PlotProps); axis off
SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 4], true, '', PlotProps);
axis off
MiniGrid = [2, nExPairs];


for TwinIdx = 1:2
    for ExIdx = 1:nExPairs
        PairIdx = ExampleIdxs{TwinIdx}(ExIdx);
        ZygIdx  = MetadataStruct.Twin1.Zygosity(PairIdx);  % sanity-check: should equal TwinIdx
        chART.sub_figure(MiniGrid, [TwinIdx, ExIdx], [], '', PlotProps, SpaceB, false);
        plot_spectra_pair(PairIdx, Spectra, FrequenciesPeriodic, Colors{ZygIdx}, PlotProps, MetadataStruct)
        title(['Pair ', num2str(PairIdx)]);
        if ExIdx == 1
            chART.plot.vertical_text(Labels{TwinIdx}, .45, .5, PlotProps)

            if TwinIdx == 2
                ylabel('Periodic power (pp)');
                xlabel('Frequency (Hz)');
            end
        end

        if TwinIdx == 2
            Axes = gca;
            Axes.Units = 'centimeters';
            Axes.Position(2) = Axes.Position(2) - 0.5;
        end
    end
end
legend({'Twin 1', 'Twin 2'}, 'FontSize', PlotProps.Text.LegendSize);
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)

%%% S) MZ

MiniGrid = [2 3];


Space = chART.sub_plot([], Grid, [3, 1], [1, 2], true, 'D', PlotProps); axis off
Space = chART.sub_plot([], Grid, [3, 1], [1, 2], false, '', PlotProps); axis off

plot_topo_pairs(TopoIdxs{1}, PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)

Space = chART.sub_plot([], Grid, [3, 3], [1, 2], true, 'E', PlotProps); axis off
Space = chART.sub_plot([], Grid, [3, 3], [1, 2], false, '', PlotProps); axis off
plot_topo_pairs(TopoIdxs{2}, PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)

chART.save_figure('Figure6_TwinIota.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Supplementary: all twin pair spectra

nPairs = numel(AllIdxs);
nCols  = 6;
nRows  = ceil(nPairs / nCols);

PlotProps = PlotProps;
PlotProps.Axes.xPadding = 3;
PlotProps.Axes.yPadding = 3;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width nRows * 3 + 6]);
Space = chART.sub_plot([], [1, 1], [1, 1], [], false, '', PlotProps);
axis off

for PairIdx = 1:nPairs
    Row = ceil(PairIdx / nCols);
    Col = mod(PairIdx - 1, nCols) + 1;
    TwinIdx = 1 + (PairIdx > nMZ);
    RowIdx = AllIdxs(PairIdx);

    chART.sub_figure([nRows, nCols], [Row, Col], [], '', PlotProps, Space, true);
    plot_spectra_pair(RowIdx, Spectra, FrequenciesPeriodic, Colors{TwinIdx}, PlotProps, MetadataStruct)
    title(RowIdx);
    if RowIdx == 24   % triplet: add third sibling at row 25
        Spec3 = squeeze(Spectra(25, 1, :));
        if ~all(isnan(Spec3))
            hold on
            plot(FrequenciesPeriodic, Spec3, '-.', 'Color', Colors{TwinIdx}, 'LineWidth', 1);
        end
    end

    if Row == nRows && Col == 1
        xlabel('Freq (Hz)');
        ylabel('Power (pp)');
        set(gca, 'XTickMode', 'auto', 'YTickMode', 'auto')
    end
end

chART.save_figure('SupplFig_7-1_TwinSpectra.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Supplementary: all twin pair iota topographies (nPairs x 4 grid)
% Columns: MZ Twin1 | MZ Twin2 | DZ Twin1 | DZ Twin2
PlotProps  = Parameters.PlotProps.Manuscript;
nTopoRows = max(numel(ZygIdxs{1}), numel(ZygIdxs{2}));

PlotProps.Axes.xPadding = 2;
PlotProps.Axes.yPadding = 2;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width nTopoRows * 3 + 4]);
Space = chART.sub_plot([], [1, 1], [1, 1], [], false, '', PlotProps);
axis off

ColLabels = {'MZ Twin 1', 'MZ Twin 2', 'DZ Twin 1', 'DZ Twin 2'};

for TwinIdx = 1:2
    for RowIdx = 1:numel(ZygIdxs{TwinIdx})
        PairIdx = ZygIdxs{TwinIdx}(RowIdx);
        for MemberIdx = 1:2
            ColIdx = (TwinIdx - 1) * 2 + MemberIdx;
            T = squeeze(StandardTopographies(PairIdx, MemberIdx, :, REMStageIdx, IotaBandIdx));

            chART.sub_figure([nTopoRows, 4], [RowIdx, ColIdx], [], '', PlotProps, Space, false);
            if ~all(isnan(T))
                chART.plot.eeglab_topoplot(T, Chanlocs, [], [], '', 'Linear', PlotProps);
            else
                axis off
            end

            % if RowIdx == 1
            %     title(ColLabels{ColIdx})
            % end
            title(PairIdx);

            RecName = MetadataStruct.(['Twin', num2str(MemberIdx)]).File{PairIdx};
        end
    end
end

chART.save_figure('SupplFig_7-2_TwinTopographies.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% 3.4 Iota in twins (Fig 7)
% Statistics matching the section 3.4 paragraphs. Four sub-sections:
%   (a) Peak prevalence per zygosity (Fig 7A) -- descriptive counts
%   (b) Within-pair Pearson correlation per measure x zygosity (Fig 7B)
%   (c) MZ vs DZ correlation comparison (Fisher's z, independent samples)
%       -- replaces "rcomparison stat todo" in the paper
%   (d) Falconer's ACE model per measure -- replaces "we found that..."
%       in the paper; mirrors Stats_Twins.m but emits fragments.

section_header('3.4 Iota in twins (Fig 7)')


%%% (a) Peak prevalence per zygosity (descriptive, Fig 7A)
fprintf('Twin pair iota peak prevalence:\n');
for ZygIdx = 1:2
    Idxs = ZygIdxs{ZygIdx};
    T1HasPeak = ~isnan(MetadataStruct.Twin1.R_PeakFrequency_Iota(Idxs));
    T2HasPeak = ~isnan(MetadataStruct.Twin2.R_PeakFrequency_Iota(Idxs));
    nBoth    = nnz(T1HasPeak & T2HasPeak);
    nOne     = nnz(xor(T1HasPeak, T2HasPeak));
    nNeither = nnz(~T1HasPeak & ~T2HasPeak);
    nTot     = numel(Idxs);
    fprintf('  %s (pairs = %s): both = %s (%s), one only = %s (%s), neither = %s (%s)\n', ...
        Labels{ZygIdx}, n_string(nTot), ...
        n_string(nBoth),    pct_string(nBoth/nTot), ...
        n_string(nOne),     pct_string(nOne/nTot), ...
        n_string(nNeither), pct_string(nNeither/nTot));
end


%%% (b) Within-pair correlations per measure x zygosity (matches Fig 7B)
% Stores correlations + p + N per zygosity for the Fisher z step below.
rMZ = nan(1, numel(Measures)); pMZ = rMZ; nMZpair = rMZ;
rDZ = nan(1, numel(Measures)); pDZ = rDZ; nDZpair = rDZ;

for MeasureIdx = 1:numel(Measures)
    Measure = Measures{MeasureIdx};
    for ZygIdx = 1:2
        D1 = MetadataStruct.Twin1.(Measure)(ZygIdxs{ZygIdx});
        D2 = MetadataStruct.Twin2.(Measure)(ZygIdxs{ZygIdx});
        Valid = isfinite(D1) & isfinite(D2);
        if nnz(Valid) >= 3
            [r, p] = corr(D1(Valid), D2(Valid));
        else
            r = NaN; p = NaN;
        end
        if ZygIdx == 1
            rMZ(MeasureIdx) = r; pMZ(MeasureIdx) = p; nMZpair(MeasureIdx) = nnz(Valid);
        else
            rDZ(MeasureIdx) = r; pDZ(MeasureIdx) = p; nDZpair(MeasureIdx) = nnz(Valid);
        end
    end
end

fprintf('\nWithin-pair Pearson correlations (twin 1 vs twin 2):\n');
for MeasureIdx = 1:numel(Measures)
    fprintf('  %s\n', MeasureTitles{MeasureIdx});
    fprintf('    MZ: %s\n', corr_fragment(rMZ(MeasureIdx), pMZ(MeasureIdx), nMZpair(MeasureIdx), 'twin pairs'));
    fprintf('    DZ: %s\n', corr_fragment(rDZ(MeasureIdx), pDZ(MeasureIdx), nDZpair(MeasureIdx), 'twin pairs'));
end


%%% (c) Fisher's z: MZ vs DZ correlation comparison per measure
% --- new (replaces "rcomparison stat todo" in the paper). Independent
% samples (MZ pairs and DZ pairs are different families), so Fisher's z
% is the right test (Steiger's would be wrong here).
fprintf('\nMZ vs DZ correlation difference (Fisher''s z, independent samples):\n');
for MeasureIdx = 1:numel(Measures)
    if isfinite(rMZ(MeasureIdx)) && isfinite(rDZ(MeasureIdx)) && ...
            nMZpair(MeasureIdx) > 3 && nDZpair(MeasureIdx) > 3
        Out = compare_corr_fisher(rMZ(MeasureIdx), nMZpair(MeasureIdx), ...
                                  rDZ(MeasureIdx), nDZpair(MeasureIdx), 'both', 0.05, 'twin pairs');
        fprintf('  %s: %s (%s)\n', MeasureTitles{MeasureIdx}, ...
            stat_fragment(Out), sig_phrase(Out.p));
    else
        fprintf('  %s: insufficient data\n', MeasureTitles{MeasureIdx});
    end
end


%%% (d) Falconer's ACE model per measure
% --- replicates Stats_Twins.m logic and emits A/C/E fragments. Reasonable
% only when rMZ > rDZ; otherwise A goes negative (clipped to 0% in the
% reported percentage but the raw value remains visible).
fprintf('\nFalconer''s ACE decomposition per measure (h^2 = 2*(rMZ - rDZ)):\n');
for MeasureIdx = 1:numel(Measures)
    if isfinite(rMZ(MeasureIdx)) && isfinite(rDZ(MeasureIdx))
        FragACE = falconer_fragment(rMZ(MeasureIdx), rDZ(MeasureIdx));
        fprintf('  %s: %s\n', MeasureTitles{MeasureIdx}, FragACE);
    else
        fprintf('  %s: insufficient data\n', MeasureTitles{MeasureIdx});
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions


function plot_iota_peak_prevalence(MetadataStruct, ZygIdxs, Colors, ShortLabels, PlotProps)

GrayColor = [.7 .7 .7];

hold on
for ZygIdx = 1:2
    Idxs = ZygIdxs{ZygIdx};
    T1HasPeak = ~isnan(MetadataStruct.Twin1.R_PeakFrequency_Iota(Idxs));
    T2HasPeak = ~isnan(MetadataStruct.Twin2.R_PeakFrequency_Iota(Idxs));

    nBoth    = nnz(T1HasPeak & T2HasPeak);
    nOne     = nnz(xor(T1HasPeak, T2HasPeak));
    nNeither = nnz(~T1HasPeak & ~T2HasPeak);

    LightColor = chART.utils.pale_colors(Colors{ZygIdx}, 0.2);
    BarColors  = [Colors{ZygIdx}; LightColor;GrayColor];

    Labels = {}; if ZygIdx == 1; Labels = {'Both have iota', 'Neither', 'One only'}; end
    Bars = chART.plot.stacked_bars(100*[nBoth,  nNeither, nOne]./numel(T1HasPeak), ZygIdx, [], Labels, PlotProps, BarColors);

    if ZygIdx == 2
        for k = 1:numel(Bars); Bars(k).HandleVisibility = 'off'; end
    end
end

xticks(1:2)
xticklabels(ShortLabels)
ylabel('% twin pairs');
ylim([0 100])
set(legend, 'ItemTokenSize', [10 10], 'Location', 'northeast', 'FontSize', PlotProps.Text.LegendSize)
end


function plot_twin_scatter(Measure, SizeVariable, MetadataStruct, Colors, Labels, Title, XLabel, YLabel, PlotProps)


AnyNans = isnan(MetadataStruct.Twin1.(Measure)) | isnan(MetadataStruct.Twin2.(Measure));

MetadataStruct.Twin1(AnyNans, :) = [];
MetadataStruct.Twin2(AnyNans, :) = [];

hold on
Lims = [min( [MetadataStruct.Twin1.(Measure);  MetadataStruct.Twin2.(Measure)]), ...
    max( [MetadataStruct.Twin1.(Measure);  MetadataStruct.Twin2.(Measure)])];
plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off');
xlim(Lims)
Lims(2) = Lims(2)+.2*diff(Lims);
ylim(Lims)
for ZygIdx = 1:2
    Indexes = MetadataStruct.Twin1.Zygosity == ZygIdx;
    Data1 = MetadataStruct.Twin1.(Measure)(Indexes);
    Data2 = MetadataStruct.Twin2.(Measure)(Indexes);
    [r, p] = corr(Data1, Data2, 'Rows', 'pairwise');
    Amp1 = MetadataStruct.Twin1.(SizeVariable)(Indexes);
    Amp2 = MetadataStruct.Twin2.(SizeVariable)(Indexes);
    AvgAmp = mean([Amp1(:), Amp2(:)], 2, 'omitnan');
    Size = mat2gray(AvgAmp, [20 60]);

    if p < .001
        PLabel = 'p<.001';
    else
        PLabel = ['p=', strrep(num2str(p, '%.3f'), '0.', '.')];
    end
    scatter(Data1, Data2, Size, 'filled', ...
        'MarkerFaceColor', Colors{ZygIdx}, 'MarkerFaceAlpha', .75, ...
        'DisplayName', [Labels{ZygIdx}, ' (R=', strrep(num2str(round(r, 2)), '0.', '.'), ', ', PLabel, ')']);
end
legend
chART.set_axis_properties(PlotProps)

title(Title);
xlabel(XLabel);
ylabel(YLabel);

set(legend, 'ItemTokenSize', [10 10],  'Location', 'northwest', 'FontSize', PlotProps.Text.LegendSize)
end


function plot_spectra_pair(PairIdx, Spectra, FrequenciesPeriodic, Color, PlotProps, MetadataStruct)

YLim = [-.05 .5];
PlotProps.Text.TitleSize = PlotProps.Text.AxisSize;
PlotProps.Text.AxisSize = PlotProps.Text.LegendSize;
LineStyles = {'-', ':'};
hold on
for TwinIdx = 1:2
    Spec = squeeze(Spectra(PairIdx, TwinIdx, :));
        plot(FrequenciesPeriodic, Spec, LineStyles{TwinIdx}, 'Color', Color, 'LineWidth', 1.5);

           Field = ['Twin', num2str(TwinIdx)];
    PeakFreq = MetadataStruct.(Field).R_PeakFrequency_Iota(PairIdx);
         PeakAmp = Spec(dsearchn(FrequenciesPeriodic', PeakFreq));


     if ~isnan(PeakFreq) 
         plot([PeakFreq PeakFreq], [YLim(1), PeakAmp], LineStyles{TwinIdx}, ...
            'Color', 'k', 'LineWidth', 0.5, 'HandleVisibility', 'off');
    end
end
ylim(YLim)
chART.set_axis_properties(PlotProps)
xlim([3 45])
end


function plot_topo_pairs(PairIdxs, PeriodicTopographies, Chanlocs, REMStageIdx, IotaBandIdx, MiniGrid, Space, PlotProps)

PlotProps.Colorbar.Location = 'southoutside';
PlotProps.Text.TitleSize = PlotProps.Text.AxisSize;
PlotProps.Text.AxisSize = PlotProps.Text.LegendSize;
for ExIdx = 1:numel(PairIdxs)
    PairIdx = PairIdxs(ExIdx);
    AllT = squeeze(PeriodicTopographies(PairIdx, :, :, REMStageIdx, IotaBandIdx));
    MaxVal = max(AllT(~isnan(AllT)), [], 'omitnan');
    CLim = []; if ~isempty(MaxVal) && ~isnan(MaxVal); CLim = [0, MaxVal]; end

    for TwinIdx = 1:2
        T = squeeze(PeriodicTopographies(PairIdx, TwinIdx, :, REMStageIdx, IotaBandIdx));
        chART.sub_figure(MiniGrid, [TwinIdx, ExIdx], [], '', PlotProps, Space, false);

        if ~all(isnan(T))
            chART.plot.eeglab_topoplot(T, Chanlocs, [], CLim, '', 'Linear', PlotProps);
        end

        if ExIdx ==1
            chART.plot.vertical_text(['Twin ', num2str(TwinIdx)], .15, .5, PlotProps)
            LegendLabel = 'pp';
        else
            LegendLabel = ' ';
        end

        if TwinIdx == 1
            title(['Pair ', num2str(PairIdx)]);
            ax = gca;
            ax.Units = 'centimeters';
            ax.Position(2) =   ax.Position(2) - .3;
        else
            ax = gca;
            pos = ax.Position;
            CB = chART.plot.pretty_colorbar('Linear', CLim, LegendLabel, PlotProps);
            ax.Position = pos;   % restore original axes size
            CB.Units = 'centimeters';
            CB.Position(2) = CB.Position(2) + .5;
        end

    end

end
end
