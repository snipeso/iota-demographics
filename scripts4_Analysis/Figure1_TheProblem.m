%%% These scripts plot Figure 1, outlining the main obstacle to studying
%%% iota: the high individual variability

clc
clear
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

PlotProps = Parameters.PlotProps.Manuscript;

%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'IttyBittyIota'));

% load in analyses on preprocessed data
CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Metadata', 'ScoringIndexes', 'ScoringLabels', 'Chanlocs')


Metadata(isnan(Metadata.N3_Power_Delta)|isinf(Metadata.N3_Power_Delta), :) = []; % TEMP until rerun, then replace with isEmpty

Metadata = fix_nin_sessions(Metadata);

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

MetadataUnique_OG = unique_metadata(Metadata, 'Participant');


PlotBands = {'W_PeakAmplitude_Alpha', 'N2_PeakAmplitude_Sigma', 'R_PeakAmplitude_Iota'};
Legend = {'W alpha', 'N2 sigma', 'R iota'};
% Colors = {[.7 .7 .7], [.5 .5 .5], [.3 .3 .3], chART.color_picker(1, '', 'orange')};


Colors = select_band_colors(extractAfter(PlotBands, '_PeakAmplitude_'));
figure('Units','centimeters','Position',[0 0 7 5])
hold on
for BandIdx = 1:numel(PlotBands)
    Amplitudes1 = MetadataUnique_OG.(PlotBands{BandIdx});
    Amplitudes1(isnan(Amplitudes1)) = 0; % set to 0 if no iota peak was found
    histogram(Amplitudes1, -.1:.1:2.2, 'FaceColor',Colors(BandIdx, :), 'EdgeColor','none')
end

chART.set_axis_properties(PlotProps)
xlabel('Peak amplitude')
ylabel('# participants')
legend(Legend, 'Location','northeast')
set(legend, 'itemtokensize', [10 10])



%% iota ICC

PlotProps.Scatter.Size = 3;
PlotProps.Line.Width = 1;
figure('Units','centimeters','Position',[0 0 7 5])
hold on
plot_icc_by_amplitude(Metadata1, Metadata2, 'Sigma', 'N2', select_band_colors({'Sigma'}), PlotProps)
plot_icc_by_amplitude(Metadata1, Metadata2, 'Iota', 'R', select_band_colors({'Iota'}), PlotProps)
ylim([.45 1])
xticks(0:.2:1.4)
legend({'N2 sigma', 'R iota'}, 'Location','southeast')
set(legend, 'itemtokensize', [10 10])

%% compare two sessions


StageName = 'R';
BandName = 'Iota';
% proportion that have a peak within 2 Hz
BandRange = 1.5; % Hz

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);
Amplitudes = mean([Metadata1.([StageName, '_PeakAmplitude_', BandName]),  Metadata2.([StageName, '_PeakAmplitude_', BandName])], 2);
isMatch = abs(Frequencies2 - Frequencies1) <= BandRange;
valid = ~isnan(isMatch);

IotaEdges = Parameters.IotaThresholds;
nIotaBins = numel(IotaEdges)-1;
Colors = chART.color_picker([1 nIotaBins], '', 'pink');

Lims = Parameters.Bands.(BandName);
InRange = nan(nIotaBins, 1);
OutofRange = InRange;

figure('Units','centimeters','Position',[0 0 6.5 6.5])
hold on


plot(Lims, Lims-BandRange, ':', 'Color',[.5 .5 .5], 'HandleVisibility', 'off')
plot(Lims, Lims+BandRange, ':', 'Color',[.5 .5 .5], 'HandleVisibility', 'off')

for BinIdx = 1:nIotaBins
    Subset = Amplitudes >= IotaEdges(BinIdx) & Amplitudes < IotaEdges(BinIdx+1);
    scatter(Metadata1.([StageName, '_PeakFrequency_', BandName])(Subset), Metadata2.([StageName, '_PeakFrequency_', BandName])(Subset), 10, ...
        'MarkerEdgeColor', 'none', ...
        'MarkerFaceColor', Colors(nIotaBins-BinIdx+1, :))

    InRange(BinIdx) = nnz(Subset & valid & isMatch);
    OutofRange(BinIdx) = nnz(Subset & valid & ~isMatch);
end
axis square
xlim(Lims)
ylim(Lims)
chART.set_axis_properties(PlotProps)
xlabel('Session 1')
ylabel('Session 2')
title('Iota center frequency')
legend(Parameters.IotaBinLabels)
set(legend, 'itemtokensize', [5 5], 'location', 'southeast')
% chART.save_figure('CorrPeaks.svg', ResultsFolder, PlotProps)


%%% plot proportion of recordings iwith differnt amplitudes
figure('Units','centimeters','Position',[0 0 6.5 6.5])

bar(Parameters.IotaBinLabels, [InRange, OutofRange], 'stacked')
box off
chART.plot.stacked_bars([InRange, OutofRange], Parameters.IotaBinLabels, [], {'Same', 'Different'}, PlotProps, chART.color_picker([1 2], '', 'pink'))
ylabel('# participants')
set(gca, 'XTickLabelRotation', 30)

Total = InRange + OutofRange;
PercentInRange = 100 * InRange ./ Total;
for BinIdx = 1:nIotaBins
    if Total(BinIdx) == 0
        continue
    end

    text(BinIdx, 6, [num2str(round(PercentInRange(BinIdx))), '%'], ...
        'Color', 'w', ...
        'FontName', PlotProps.Text.FontName, ...
        'FontSize', PlotProps.Text.LegendSize, ...
        'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle')
end
xlabel('Peak amplitude')


% CODEX TODO:
clc
disp(['All participnt'])