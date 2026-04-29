% Figure 7: Twin iota peak reliability.
% A: twin 1 vs twin 2 scatter (frequency, amplitude, bandwidth).
% B: REM periodic spectra for 5 selected MZ and 5 DZ example pairs.
% C: REM iota topographies for 3 example MZ pairs (2 x 3 grid).
% D: REM iota topographies for 3 example DZ pairs (2 x 3 grid).
% Supplementary: REM periodic spectra for all twin pairs.
% Inputs: TwinData.mat (from Analysis1_Twins)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = twinParameters();
Source     = Parameters.Paths.results;
ResultsFolder = Source; % leave it like this, I'll seperate the two later.

load(fullfile(Source, 'TwinData.mat')) % CLAUDETODO explicity indicate which variables are loaded

MZColor = chART.color_picker(1, '', 'green');    % identical (monozygotic) twins
DZColor = chART.color_picker(1, '', 'purple');   % fraternal (dizygotic) twins

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)', 'Amplitude (pp)', 'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',      'Amplitude',      'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';

%%% Pair indices for example panels (1-indexed into MZ or DZ pair lists)
ExampleMZIdx = [1 2 3 4 5];   % 5 MZ pairs shown in panel B
ExampleDZIdx = [1 2 3 4 5];   % 5 DZ pairs shown in panel B
TopoMZIdx    = [1 2 3];       % 3 MZ pairs for topography panel C
TopoDZIdx    = [1 2 3];       % 3 DZ pairs for topography panel D

MZPairCodes = PairCodes(1:nMZ);
DZPairCodes = PairCodes(nMZ+1:end);
nExMZ = numel(ExampleMZIdx);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Main Figure

Grid = [3 3];
PlotProps  = Parameters.PlotProps.Manuscript;

% PlotProps.Axes.xPadding = 5;
PlotProps.Figure.Padding = 20;

figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 20])


%%% A) Iota peak properties: twin 1 vs twin 2

for MeasureIdx = 1:numel(Measures)
    Letter   = ''; if MeasureIdx == 1; Letter = 'A'; end
    Variable = Measures{MeasureIdx};

    rMZ = corr(MZ1.(Variable), MZ2.(Variable), 'Rows', 'pairwise');
    rDZ = corr(DZ1.(Variable), DZ2.(Variable), 'Rows', 'pairwise');

    MZAmps = MZ1.(SizeVariable); MZAmps(isnan(MZAmps)) = 0;
    DZAmps = DZ1.(SizeVariable); DZAmps(isnan(DZAmps)) = 0;
    MZSize = 50 * (mat2gray(MZAmps, [0, 2]) + 0.1);
    DZSize = 50 * (mat2gray(DZAmps, [0, 2]) + 0.1);

    AllVals = [MZ1.(Variable); MZ2.(Variable); DZ1.(Variable); DZ2.(Variable)];
    Lims = [min(AllVals, [], 'omitnan'), max(AllVals, [], 'omitnan')];

    chART.sub_plot([], Grid, [1, MeasureIdx], [], true, Letter, PlotProps);
    
    hold on % CLAUDETODO: make this all a little function at the bottom of the script called plot_twin_scatter() just for the plotting code
    plot(Lims, Lims, ':', 'Color', [.5 .5 .5], 'HandleVisibility', 'off')
    scatter(DZ1.(Variable), DZ2.(Variable), DZSize, 'filled', ...
        'MarkerFaceColor', DZColor, 'MarkerFaceAlpha', .75)
    scatter(MZ1.(Variable), MZ2.(Variable), MZSize, 'filled', ...
        'MarkerFaceColor', MZColor, 'MarkerFaceAlpha', .75)
    chART.set_axis_properties(PlotProps)
    xlim(Lims); ylim(Lims)
    title(MeasureTitles{MeasureIdx})
    xlabel('Twin 1')
    ylabel(MeasureLabels{MeasureIdx})
    legend({['DZ (R=', num2str(round(rDZ, 2)), ')'], ...
            ['MZ (R=', num2str(round(rMZ, 2)), ')']}, 'Location', 'northwest')
    set(legend, 'itemtokensize', [10 10])
end


%%% B) REM spectra: 5 MZ (left) + 5 DZ (right) example pairs

SpaceB = chART.sub_plot([], Grid, [2, 1], [1, 3], true, 'B', PlotProps);
axis off
MiniGrid = [2, nExMZ];

for ExIdx = 1:nExMZ

    % MZ pair — left column
    PairCode = MZPairCodes(ExampleMZIdx(ExIdx));
    [Idx1, Idx2] = pair_indices(Metadata, PairCode); % CLAUDETODO: don't use this function. In the metadata there's the column called PairedCode which is one number per twin pair; have the indices for the examples be for the twin pairs rather than the individual, and then just identify those rows in the metadata table to find the corresopnding spectra and topographies 
    % for example: Twindexes = find(Metadata.PiredCode == ExampleSpectraPairs(ExIdx))

    chART.sub_figure(MiniGrid, [1, ExIdx], [], '', PlotProps, SpaceB, false);
    hold on  %ClaudeTODO make this a function at the bottom so you don't have to write it twice for each twin, but just call the function twice
    if ~isempty(SpectraAll{Idx1}) % ClaudeTODO: change SpectraAll to being a Recording x Frequency matrix, not a cell aray; the values should be nans if when the data is assembled theres not enough REM data, but there should not be these checks for emptiness
        plot(FrequenciesPeriodic, SpectraAll{Idx1}, '-',  'Color', MZColor, 'LineWidth', 1.5)
    end
    if ~isempty(SpectraAll{Idx2})
        plot(FrequenciesPeriodic, SpectraAll{Idx2}, '--', 'Color', MZColor, 'LineWidth', 1.5)
    end

    chART.set_axis_properties(PlotProps)
    xlim([3 45])
    if ExIdx == 1;    title('MZ (identical)');         end

    % DZ pair — right column
    PairCode = DZPairCodes(ExampleDZIdx(ExIdx));
    [Idx1, Idx2] = pair_indices(Metadata, PairCode);

    chART.sub_figure(MiniGrid, [2, ExIdx], [], '', PlotProps, SpaceB, false);
    hold on
    if ~isempty(SpectraAll{Idx1})
        plot(FrequenciesPeriodic, SpectraAll{Idx1}, '-',  'Color', DZColor, 'LineWidth', 1.5)
    end
    if ~isempty(SpectraAll{Idx2})
        plot(FrequenciesPeriodic, SpectraAll{Idx2}, '--', 'Color', DZColor, 'LineWidth', 1.5)
    end
    chART.set_axis_properties(PlotProps)
    xlim([3 45])
    if ExIdx == 1;    title('DZ (fraternal)');    end % CLAUDETODO: instead of a title, make this vertical text with chART.plot.vertical_text() see how its used in scripts4/Figure...
    if ExIdx == 1; xlabel('Frequency (Hz)'); end
    % CLAUDETODO: add ylabel 'Periodic power (pp)'
    set(gca, 'FontSize', PlotProps.Text.LegendSize)
end


%%% C) Topographies: 3 example MZ pairs (2 rows x 3 cols)

Grid = [3 2];
MiniGrid = [2 3];

IotaBandIdx = find(strcmp(BandLabels, 'Iota'));
REMStageIdx = find(ScoringIndexes == 1);

SpaceC = chART.sub_plot([], Grid, [3 1], [], true, 'C', PlotProps);axis off
SpaceC = chART.sub_plot([], Grid, [3 1], [], false, '', PlotProps); axis off
axis off

for ExIdx = 1:numel(TopoMZIdx) % CLAUDETODO tuck this into a function at the bottom of the script so it doesn't have to be repeated for each panel
    PairCode = MZPairCodes(TopoMZIdx(ExIdx));
    [Idx1, Idx2] = pair_indices(Metadata, PairCode);
    T1 = squeeze(PeriodicTopographies(Idx1, :, REMStageIdx, IotaBandIdx));
    T2 = squeeze(PeriodicTopographies(Idx2, :, REMStageIdx, IotaBandIdx));
    CLim = compute_pair_clim(T1, T2);

    chART.sub_figure(MiniGrid, [1, ExIdx], [], '', PlotProps, SpaceC, false);
    if ~all(isnan(T1))
        chART.plot.eeglab_topoplot(T1, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end

    chART.sub_figure(MiniGrid, [2, ExIdx], [], '', PlotProps, SpaceC, false);
    if ~all(isnan(T2))
        chART.plot.eeglab_topoplot(T2, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end
end


%%% D) Topographies: 3 example DZ pairs (2 rows x 3 cols)

SpaceD = chART.sub_plot([], Grid, [3 2], [], true, 'D', PlotProps);axis off
SpaceD = chART.sub_plot([], Grid, [3 2], [], false, '', PlotProps);axis off

axis off

for ExIdx = 1:numel(TopoDZIdx)
    PairCode = DZPairCodes(TopoDZIdx(ExIdx));
    [Idx1, Idx2] = pair_indices(Metadata, PairCode);
    T1 = squeeze(PeriodicTopographies(Idx1, :, REMStageIdx, IotaBandIdx));
    T2 = squeeze(PeriodicTopographies(Idx2, :, REMStageIdx, IotaBandIdx));
    CLim = compute_pair_clim(T1, T2);

    chART.sub_figure(MiniGrid, [1, ExIdx], [], '', PlotProps, SpaceD, false);
    if ~all(isnan(T1))
        chART.plot.eeglab_topoplot(T1, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end

    chART.sub_figure(MiniGrid, [2, ExIdx], [], '', PlotProps, SpaceD, false);
    if ~all(isnan(T2))
        chART.plot.eeglab_topoplot(T2, Chanlocs, [], CLim, '', 'Linear', PlotProps);
    end
end

chART.save_figure('Figure7_TwinIota.tif', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Supplementary: all twin pair spectra

nPairs = numel(PairCodes);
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
    PairCode  = PairCodes(PairIdx);

    [Idx1, Idx2] = pair_indices(Metadata, PairCode);

    chART.sub_figure([nRows, nCols], [Row, Col], [], '', PlotPropsSuppl, Space, false);
    hold on
    if ~isempty(SpectraAll{Idx1})
        plot(FrequenciesPeriodic, SpectraAll{Idx1}, '-',  'Color', PairColor, 'LineWidth', 1)
    end
    if ~isempty(SpectraAll{Idx2})
        plot(FrequenciesPeriodic, SpectraAll{Idx2}, '--', 'Color', PairColor, 'LineWidth', 1)
    end
    if PairCode == 24   % triplet: add third sibling
        Idx3 = find(Metadata.PairedCode == 25 & Metadata.TwinID == 1);
        if ~isempty(Idx3) && ~isempty(SpectraAll{Idx3})
            plot(FrequenciesPeriodic, SpectraAll{Idx3}, '-.', 'Color', PairColor, 'LineWidth', 1)
        end
    end
    xlim([3 45])
    set(gca, 'XTick', [], 'YTick', [])
    if Row == nRows && Col == 1
        xlabel('Freq (Hz)')
        ylabel('Power (pp)')
        set(gca, 'XTickMode', 'auto', 'YTickMode', 'auto')
    end
end

chART.save_figure('SupplFig_TwinSpectra.svg', Source, PlotPropsSuppl)

% CLAUDETODO: supplemtnary also of all twin pair topographies, with the
% title of each recording over the topography. It should be a 15 x 4 grid,
% with the first two columns being monozygotic pairs, and the second two
% being dyzygotic.

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [Idx1, Idx2] = pair_indices(Metadata, PairCode)
Idx1 = find(Metadata.PairedCode == PairCode & Metadata.TwinID == 1);
Idx2 = find(Metadata.PairedCode == PairCode & Metadata.TwinID == 2);
end

function CLim = compute_pair_clim(T1, T2)
Vals = [];
if ~isempty(T1); Vals = [Vals; T1(:)]; end
if ~isempty(T2); Vals = [Vals; T2(:)]; end
if isempty(Vals)
    CLim = [];
else
    CLim = [0, max(Vals, [], 'omitnan')];
end
end
