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

Metadata = readtable(fullfile(Source, 'TwinSpecparam.xls'));
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);
RMChannels = [61:64];

%%
MZ1 = Metadata(Metadata.Zygosity==1 & Metadata.TwinID ==1, :);
MZ2 = Metadata(ismember(Metadata.PairedCode, MZ1.PairedCode) & Metadata.TwinID==2, :);

DZ1 = Metadata(Metadata.Zygosity==2 & Metadata.TwinID ==1, :);
DZ2 = Metadata(ismember(Metadata.PairedCode, DZ1.PairedCode) & Metadata.TwinID==2, :);

Variable = 'HasIota';
% Variable = 'R_PeriodicPower_Iota';

Variable = 'N2_Exponent';
% Variable = 'R_Power_Iota';
% Variable = 'R_PeakFrequency_Iota';
% Variable = 'N2_PeriodicPower_Sigma';
% Variable = 'W_PeriodicPower_Alpha';

clc
rMZ = corr(MZ1.(Variable), MZ2.(Variable), 'Rows', 'pairwise');   % identical twins
rDZ = corr(DZ1.(Variable), DZ2.(Variable), 'Rows', 'pairwise');   % fraternal twins

A = 2*(rMZ - rDZ)
C = 2*rDZ - rMZ;
E = 1 - rMZ;

PlotProps = Parameters.PlotProps.Manuscript;
figure('Units','centimeters','Position',[0 0 8 8])
hold on
scatter(DZ1.(Variable), DZ2.(Variable), 'filled', 'MarkerFaceColor', chART.color_picker(1, '', 'yellow'));
scatter(MZ1.(Variable), MZ2.(Variable), 'filled', 'MarkerFaceColor', chART.color_picker(1, '', 'blue'));
chART.set_axis_properties(PlotProps)

legend({['Dizygotic (R=', num2str(round(rDZ, 2)), ')'], ['Monozygotic (R=', num2str(round(rMZ, 2)), ')']}, 'Location','northwest')
title(replace(Variable, '_', ' '))
xlabel('Twin 1')
ylabel('Twin 2')

chART.save_figure(['TwinCorr_' Variable, '.svg'], ResultsFolder, PlotProps)


%% twins with iota

MZIota = unique(MZ1.PairedCode(MZ1.HasIota|MZ2.HasIota));
DZIota = unique(DZ1.PairedCode(DZ1.HasIota|DZ2.HasIota));

PairCodes = [MZIota; DZIota];
PairCodes(PairCodes==25) = [];% this is a triplet

nPairs = numel(PairCodes);

Grid = [5 2];

Colors = chART.color_picker([2, 3]);

figure('Units','centimeters','Position',[0 0 20 20])
for PairIdx = 1:nPairs

    subplot(Grid(1), Grid(2), PairIdx)
    hold on
    Idx = Metadata.PairedCode==PairCodes(PairIdx) & Metadata.TwinID==1;
    File = Metadata.File{Idx};
    TwinType = Metadata.Zygosity(Idx);

    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle','-', 'Color', squeeze(Colors(3, :, TwinType)))

    Idx = Metadata.PairedCode==PairCodes(PairIdx) & Metadata.TwinID==2;
    File = Metadata.File{Idx};
    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle',':', 'Color', squeeze(Colors(1, :, TwinType)))
    chART.set_axis_properties(PlotProps)
    ylabel('PSD')
    if PairCodes(PairIdx) == 24

        Idx = Metadata.PairedCode==25 & Metadata.TwinID==1;
        File = Metadata.File{Idx};
        [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels);
        plot(Freqs, Power, 'LineWidth',2, 'LineStyle','--', 'Color', squeeze(Colors(2, :, TwinType)))

    end

    axis tight
    % title(extractBefore(Metadata.File{Idx}, '_'))
end
xlabel('Frequency (Hz)')
chART.save_figure('PairsWithIota.svg', ResultsFolder, PlotProps)


%% Twins without iota

NoIota = setdiff(Metadata.PairedCode, [PairCodes; 25]);
nPairs = numel(NoIota);

Grid = [6 4];

Colors = chART.color_picker([2, 3]);

figure('Units','centimeters','Position',[0 0 30 25])
for PairIdx = 1:nPairs

    subplot(Grid(1), Grid(2), PairIdx)
    hold on
    Idx = Metadata.PairedCode==NoIota(PairIdx) & Metadata.TwinID==1;
    File = Metadata.File{Idx};
    TwinType = Metadata.Zygosity(Idx);

    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle','-', 'Color', squeeze(Colors(3, :, TwinType)))

    Idx = Metadata.PairedCode==NoIota(PairIdx) & Metadata.TwinID==2;
    File = Metadata.File{Idx};
    [Power, Freqs] = get_spectra(fullfile(SourcePower, [File, '.mat']), RMChannels);
    plot(Freqs, Power, 'LineWidth',2, 'LineStyle',':', 'Color', squeeze(Colors(1, :, TwinType)))
    chART.set_axis_properties(PlotProps)
    ylabel('PSD')

    axis tight
    title(extractBefore(Metadata.File{Idx}, '_'))
end
xlabel('Frequency (Hz)')
chART.save_figure('PairsWithOUTIota.svg', ResultsFolder, PlotProps)




function [Power, FrequenciesPeriodic] = get_spectra(Path, RMChannels)
load(Path, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring')

Power = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power(RMChannels, :, :) = [];

Power = squeeze(mean(mean(Power(:, Scoring==1, :), 2, 'omitnan'), 1, 'omitnan'));

end