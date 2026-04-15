clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
CacheDir = Paths.Cache;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
AmplitudeThreshold = Parameters.AmplitudeThreshold;

PlotProps = Parameters.PlotProps.Manuscript;

%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')


% CycleData(CycleData.R_PeakFrequency_Iota<27, :) = [];
CycleData(CycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = []; % based on corr between sessions

BW = CycleData.R_PeakBandwidth_Iota > SplitBandwidthValue; % based on distribution
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);



%% Suppl figure all bands and cycles



PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;
PlotProps.Figure.Padding = 20;
Type = 'CustomPower_';
Variables = {'CycleIdx', 'REMDur', 'meanREMDur'};

Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 20 30])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)

        X = CycleData.(Variables{VariableIdx});
        Y = CycleData.([Type, BandLabels{BandIdx}]);

        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
plot_scatterplot_band(CycleData, [Type, BandLabels{BandIdx}], PlotProps, Parameters.IotaThresholds, [3 70])

        scatter(X, Y, mat2gray(CycleData.R_PeakAmplitude_Iota, [.01 40]), CycleData.Age, 'filled', 'MarkerFaceAlpha',.2)
        hold on
        chART.set_axis_properties(PlotProps)

        Valid = ~isnan(X) & ~isnan(Y);
        X = X(Valid);
        Y = Y(Valid);


        if numel(X) > 2 && numel(unique(X)) > 1
            Fit = polyfit(X, Y, 1);
            XFit = linspace(min(X), max(X), 100);
            YFit = polyval(Fit, XFit);
            plot(XFit, YFit, 'Color', [.5 .5 .5], 'LineWidth', 2)

            [R, p] = corr(X, Y, 'Rows', 'complete', 'Type', 'Pearson');

            if p < .05
                RString = num2str(R, '%.2f');
                RString = replace(RString, '0.', '.');
                PString = replace(num2str(p, '%.3f'), '0.', '.');

                text(.03, .97, ['r=', RString, '; p=', PString], ...
                    'Units', 'normalized', ...
                    'HorizontalAlignment', 'left', ...
                    'VerticalAlignment', 'top', ...
                    'FontName', PlotProps.Text.FontName, ...
                    'FontSize', PlotProps.Text.AxisSize, ...
                    'Color', [.3 .3 .3])
            end
        end
        axis tight
        colormap(PlotProps.Color.Maps.Rainbow)
        clim([10 60])
        % xlabel(Variables{VariableIdx})
        if VariableIdx ==1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        if BandIdx == 1
            title(Variables{VariableIdx})
        end
    end
end



%% quality check figure (eventually incporate?)


% check bandwidths
figure('Units','centimeters','Position',[0 0 7 6]);hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',[.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10])