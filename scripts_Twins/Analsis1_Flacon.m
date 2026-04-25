% Twin iota peak reliability (Falconer's ACE model).
% Panel A: twin 1 vs twin 2 scatter for frequency, amplitude, bandwidth.
% Panel B: REM periodic power spectra for every twin pair.
% Inputs: TwinSpecparam.csv; Specparam mat files

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = twinParameters();
Paths      = Parameters.Paths;
Source     = Paths.results;
SourcePower = Paths.specparam;
ResultsFolder = Paths.results;

PlotProps = Parameters.PlotProps.Manuscript;

Metadata = readtable(fullfile(Source, 'TwinSpecparam.csv'));
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup twin pairs

MZ1 = Metadata(Metadata.Zygosity == 1 & Metadata.TwinID == 1, :);
MZ2 = Metadata(ismember(Metadata.PairedCode, MZ1.PairedCode) & Metadata.TwinID == 2, :);

DZ1 = Metadata(Metadata.Zygosity == 2 & Metadata.TwinID == 1, :);
DZ2 = Metadata(ismember(Metadata.PairedCode, DZ1.PairedCode) & Metadata.TwinID == 2, :);

PairCodes = [unique(MZ1.PairedCode); unique(DZ1.PairedCode)];
PairCodes(PairCodes == 25) = [];  % triplet: handled as 3rd line under pair 24
nPairs = numel(PairCodes);

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureLabels = {'Frequency (Hz)',        'Amplitude (pp)',        'Bandwidth (Hz)'};
MeasureTitles = {'Frequency',             'Amplitude',             'Bandwidth'};
SizeVariable  = 'R_PeakAmplitude_Iota';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Stats

clc
for MeasureIdx = 1:numel(Measures)
    disp(['--- ', replace(Measures{MeasureIdx}, '_', ' '), ' ---'])
    falconers(MZ1.(Measures{MeasureIdx}), MZ2.(Measures{MeasureIdx}), ...
              DZ1.(Measures{MeasureIdx}), DZ2.(Measures{MeasureIdx}));
end

disp('--- Frequency within 2 Hz ---')
report_within_range(MZ1.R_PeakFrequency_Iota, MZ2.R_PeakFrequency_Iota, 'R_PeakFrequency_Iota', 2, 'MZ');
report_within_range(DZ1.R_PeakFrequency_Iota, DZ2.R_PeakFrequency_Iota, 'R_PeakFrequency_Iota', 2, 'DZ');


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Figure

MZColor = chART.color_picker(1, '', 'blue');
DZColor = chART.color_picker(1, '', 'yellow');
Stage   = 1;  % REM (ScoringIndex == 1)

Grid = [3, 3];
PlotProps.Axes.xPadding = 20;
PlotProps.Figure.Padding = 20;

figure('Units', 'centimeters', 'Position', [0 0 20 14])


%%% A) iota peak properties: twin 1 vs twin 2
for MeasureIdx = 1:numel(Measures)
    Variable = Measures{MeasureIdx};
    Letter = ''; if MeasureIdx == 1; Letter = 'A'; end

    rMZ = corr(MZ1.(Variable), MZ2.(Variable), 'Rows', 'pairwise');
    rDZ = corr(DZ1.(Variable), DZ2.(Variable), 'Rows', 'pairwise');

    MZAmps = MZ1.(SizeVariable); MZAmps(isnan(MZAmps)) = 0;
    DZAmps = DZ1.(SizeVariable); DZAmps(isnan(DZAmps)) = 0;
    MZSize = 50 * (mat2gray(MZAmps, [0, 2]) + 0.1);
    DZSize = 50 * (mat2gray(DZAmps, [0, 2]) + 0.1);

    AllVals = [MZ1.(Variable); MZ2.(Variable); DZ1.(Variable); DZ2.(Variable)];
    Lims = [min(AllVals, [], 'omitnan'), max(AllVals, [], 'omitnan')];

    chART.sub_plot([], Grid, [1, MeasureIdx], [], true, Letter, PlotProps);
    hold on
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
        legend({['DZ  (R=', num2str(round(rDZ, 2)), ')'], ...
                ['MZ  (R=', num2str(round(rMZ, 2)), ')']}, 'Location', 'northwest')
        set(legend, 'itemtokensize', [10 10])

end


%%% B) REM periodic power spectra per twin pair
Space = chART.sub_plot([], Grid, [3, 1], [2, 3], true, 'B', PlotProps); axis off;
PlotProps.Axes.xPadding = 3;
PlotProps.Axes.yPadding = 3;
PlotProps.Figure.Padding = 5;
Space = chART.sub_plot([], Grid, [3, 1], [2, 3], true, '', PlotProps); axis off;

Colors  = chART.color_picker([2, 3]);
nCols   = 6;
nRows   = ceil(nPairs / nCols);
MiniGrid = [nRows, nCols];

for PairIdx = 1:nPairs
    Row = ceil(PairIdx / nCols);
    Col = mod(PairIdx - 1, nCols) + 1;

    chART.sub_figure(MiniGrid, [Row, Col], [], '', PlotProps, Space, true);
    hold on

    Idx1 = Metadata.PairedCode == PairCodes(PairIdx) & Metadata.TwinID == 1;
    TwinType = Metadata.Zygosity(Idx1);
    [Power1, Freqs] = get_spectra(fullfile(SourcePower, [Metadata.File{Idx1}, '.mat']), Parameters.Channels.Remove, Stage);
    plot(Freqs, Power1, 'LineWidth', 2, 'LineStyle', '-',  'Color', squeeze(Colors(3, :, TwinType)))

    Idx2 = Metadata.PairedCode == PairCodes(PairIdx) & Metadata.TwinID == 2;
    [Power2, ~]     = get_spectra(fullfile(SourcePower, [Metadata.File{Idx2}, '.mat']), Parameters.Channels.Remove, Stage);
    plot(Freqs, Power2, 'LineWidth', 2, 'LineStyle', ':',  'Color', squeeze(Colors(1, :, TwinType)))

    if PairCodes(PairIdx) == 24  % triplet: add third sibling
        Idx3 = Metadata.PairedCode == 25 & Metadata.TwinID == 1;
        [Power3, ~] = get_spectra(fullfile(SourcePower, [Metadata.File{Idx3}, '.mat']), Parameters.Channels.Remove, Stage);
        plot(Freqs, Power3, 'LineWidth', 2, 'LineStyle', '--', 'Color', squeeze(Colors(2, :, TwinType)))
    end

    chART.set_axis_properties(PlotProps)
    xlim([3 45])
    if Row == nRows && Col == 1
        ylabel('Periodic power (pp)')
        xlabel('Frequency (Hz)')
    end
end

chART.save_figure('Figure_TwinIota.svg', ResultsFolder, PlotProps)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [Power, FrequenciesPeriodic] = get_spectra(Path, RemoveChannels, Stage)
load(Path, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring')
Power = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power(RemoveChannels, :, :) = [];
Power = squeeze(mean(mean(Power(:, Scoring == Stage, :), 2, 'omitnan'), 1, 'omitnan'));
end
