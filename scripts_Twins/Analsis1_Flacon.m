clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Parameters

Parameters = twinParameters();
Paths = Parameters.Paths;
Source = Paths.results;
SourcePower = Paths.specparam;
ResultsFolder = Paths.results;

Metadata = readtable(fullfile(Source, 'TwinSpecparam.csv'));
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);

%%
MZ1 = Metadata(Metadata.Zygosity==1 & Metadata.TwinID ==1, :);
MZ2 = Metadata(ismember(Metadata.PairedCode, MZ1.PairedCode) & Metadata.TwinID==2, :);

DZ1 = Metadata(Metadata.Zygosity==2 & Metadata.TwinID ==1, :);
DZ2 = Metadata(ismember(Metadata.PairedCode, DZ1.PairedCode) & Metadata.TwinID==2, :);

Variable = 'HasIota';
Variable = 'R_PeriodicPower_Iota';
Variable = 'R_PeakFrequency_Iota';
% Variable = 'N2_PeakFrequency_Sigma';
SizeVariable = 'R_PeakAmplitude_Iota';
% Variable = 'R_PeakAmplitude_Iota';
% Variable = 'R_PeakBandwidth_Iota';

% Variable = 'N2_Exponent';
% Variable = 'R_Power_Iota';
% Variable = 'R_PeakFrequency_Iota';
% Variable = 'N2_PeriodicPower_Sigma';
% Variable = 'W_PeriodicPower_Alpha';

% clc
% rMZ = corr(MZ1.(Variable), MZ2.(Variable), 'Rows', 'pairwise');   % identical twins
% rDZ = corr(DZ1.(Variable), DZ2.(Variable),  'Rows', 'pairwise');   % fraternal twins
% 
% A = 2*(rMZ - rDZ)
% C = 2*rDZ - rMZ;
% E = 1 - rMZ;

clc
falconers(MZ1.(Variable), MZ2.(Variable), DZ1.(Variable), DZ2.(Variable));

%% proportion of twin pairs within 2 Hz (and bootstrap vs chance)

RangeHz = 2;
Variable = 'R_PeakFrequency_Iota';
clc
report_within_range(MZ1, MZ2, Variable, RangeHz, 'MZ');
report_within_range(DZ1, DZ2, Variable, RangeHz, 'DZ');


%%

PlotProps = Parameters.PlotProps.Manuscript;
figure('Units','centimeters','Position',[0 0 8 8])
hold on
scatter(DZ1.(Variable), DZ2.(Variable),  100*(mat2gray(DZ1.(SizeVariable))+.1), 'filled', 'MarkerFaceColor', chART.color_picker(1, '', 'yellow'), 'MarkerFaceAlpha',.75);
scatter(MZ1.(Variable), MZ2.(Variable), 100*(mat2gray(MZ1.(SizeVariable))+.1), 'filled', 'MarkerFaceColor', chART.color_picker(1, '', 'blue'), 'MarkerFaceAlpha',.75);
chART.set_axis_properties(PlotProps)

legend({['Dizygotic (R=', num2str(round(rDZ, 2)), ')'], ['Monozygotic (R=', num2str(round(rMZ, 2)), ')']}, 'Location','northwest')
set(legend, 'itemtokensize', [10 10])
title(replace(Variable, '_', ' '))
xlabel('Twin 1')
ylabel('Twin 2')
% xlim([25 40])
% ylim([25 40])
chART.save_figure(['TwinCorr_' Variable, '.svg'], ResultsFolder, PlotProps)


%% twins with iota
RMChannels = [20 56 22 52 29 34 44 49 59 60];

MZIota = unique(MZ1.PairedCode);
DZIota = unique(DZ1.PairedCode);

PairCodes = [MZIota; DZIota];
PairCodes(PairCodes==25) = [];% this is a triplet

nPairs = numel(PairCodes);

Grid = [5 6];

Stage = 1;
Colors = chART.color_picker([2, 3]);

figure('Units','centimeters','Position',[0 0 35 20])
for PairIdx = 1:nPairs

    subplot(Grid(1), Grid(2), PairIdx)
    hold on
    Idx = Metadata.PairedCode==PairCodes(PairIdx) & Metadata.TwinID==1;
    File = Metadata.File{Idx};
    TwinType = Metadata.Zygosity(Idx);

    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels, Stage);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle','-', 'Color', squeeze(Colors(3, :, TwinType)))

    Idx = Metadata.PairedCode==PairCodes(PairIdx) & Metadata.TwinID==2;
    File = Metadata.File{Idx};
    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels, Stage);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle',':', 'Color', squeeze(Colors(1, :, TwinType)))
    chART.set_axis_properties(PlotProps)
    xlim([3 45])
    if PairCodes(PairIdx) == 24

        Idx = Metadata.PairedCode==25 & Metadata.TwinID==1;
        File = Metadata.File{Idx};
        [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels, Stage);
        plot(Freqs, Power, 'LineWidth',2, 'LineStyle','--', 'Color', squeeze(Colors(2, :, TwinType)))

    end
    if PairIdx==25
        ylabel('PSD')
        xlabel('Frequency (Hz)')

    end
    % title(extractBefore(Metadata.File{Idx}, '_'))
end
chART.save_figure(['PairsWithIota_', num2str(Stage), '.svg'], ResultsFolder, PlotProps)


function [Power, FrequenciesPeriodic] = get_spectra(Path, RMChannels, Stage)
load(Path, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring')

Power = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power(RMChannels, :, :) = [];

Power = squeeze(mean(mean(Power(:, Scoring==Stage, :), 2, 'omitnan'), 1, 'omitnan'));

end

function report_within_range(Twin1, Twin2, Variable, RangeHz, Label)
Vec1 = Twin1.(Variable);
Vec2 = Twin2.(Variable);
Valid = ~isnan(Vec1) & ~isnan(Vec2);

Vec1 = Vec1(Valid);
Vec2 = Vec2(Valid);

Match = abs(Vec2 - Vec1) <= RangeHz;
ObsProp = mean(Match);
Out = bootstrap_within_diff(Vec1, Vec2, RangeHz);

pStr = ['=', num2str(Out.p_ge, '%.3f')];
if Out.p_ge < 0.001
    pStr = '<.001';
end

disp([Label, ' ', Variable, ' within ', num2str(RangeHz), ' Hz: ', ...
    num2str(round(100*ObsProp, 1)), '% (', num2str(sum(Match)), '/', num2str(nnz(Valid)), ' valid pairs); ', ...
    'chance=', num2str(round(100*Out.chanceLevel, 1)), '% (p', pStr, ')'])
end
