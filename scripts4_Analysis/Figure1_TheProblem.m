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



%%

PlotProps.Scatter.Size = 3;
PlotProps.Line.Width = 1;
figure('Units','centimeters','Position',[0 0 7 5])
hold on
plot_icc_by_amplitude(Metadata1, Metadata2, 'Sigma', 'N2', select_band_colors({'Sigma'}), PlotProps)
plot_icc_by_amplitude(Metadata1, Metadata2, 'Iota', 'R', select_band_colors({'Iota'}), PlotProps)
ylim([.45 1])
legend({'N2 sigma', 'R iota'}, 'Location','southeast')
set(legend, 'itemtokensize', [10 10])