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
ResultsFolder = check_folder(fullfile(Paths.Results, 'CyclePower'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')

CycleData(CycleData.R_PeakFrequency_Iota<27, :) = [];
CycleData(CycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = []; % based on corr between sessions

% check bandwidths
figure('Units','centimeters','Position',[0 0 7 6]);hold on
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',[.7 .7 .7])
histogram(Metadata.R_PeakBandwidth_Iota(Metadata.R_PeakAmplitude_Iota>AmplitudeThreshold), 1:22, 'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'red'))
chART.set_axis_properties(PlotProps)
xlabel('R iota bandwidth')
legend({['< ', num2str(AmplitudeThreshold)], ['> ', num2str(AmplitudeThreshold)]})
set(legend, 'itemtokensize', [10 10])
chART.save_figure('Bandwidths.svg', ResultsFolder, PlotProps)

BW = CycleData.R_PeakBandwidth_Iota > SplitBandwidthValue; % based on distribution
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);



%% what correlates with iota, basic check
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



%% check split by bandwdith


Colors = [chART.color_picker(1, '', 'blue'); chART.color_picker(1, '', 'yellow')];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.labelPadding = 0;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 20;
PlotProps.Scatter.Alpha = .3;
Type = 'CustomPower_';
Variables = {'CycleIdx', 'REMDur', 'nREMbouts'};

Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 20 30])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)

        X = CycleData.(Variables{VariableIdx});
        Y = CycleData.([Type, BandLabels{BandIdx}]);

        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
        plot_scattercloud(CycleData, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], PlotProps, 'Bandwidth', false, Colors)
       legend off
        % xlabel(Variables{VariableIdx})
        if VariableIdx ==1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        if BandIdx == 1
            title(Variables{VariableIdx})
        end
    end
end
legend({'Broad', 'Narrow'})

chART.save_figure('BandwidthByCycle.svg', ResultsFolder, PlotProps)



%% check split by age

IsMinor = CycleData.Age <20; % based on distribution
CycleData.Minor = repmat({'Adult'}, size(CycleData, 1), 1);
CycleData.Minor(IsMinor) = repmat({'Minor'}, nnz(IsMinor), 1);

Colors = [chART.color_picker(1, '', 'gray'); chART.color_picker(1, '', 'red')];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.labelPadding = 0;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 20;
PlotProps.Scatter.Alpha = .3;
Type = 'CustomPower_';
Variables = {'CycleIdx', 'REMDur', 'meanREMDur'};

Grid = [numel(BandLabels), numel(Variables)];

figure('Units','centimeters','Position',[0 0 20 30])
for BandIdx = 1:numel(BandLabels)
    for VariableIdx = 1:numel(Variables)

        X = CycleData.(Variables{VariableIdx});
        Y = CycleData.([Type, BandLabels{BandIdx}]);

        chART.sub_plot([], Grid, [BandIdx, VariableIdx], [], true, '', PlotProps);
        plot_scattercloud(CycleData, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], PlotProps, 'Minor', false, Colors)
       legend off
        % xlabel(Variables{VariableIdx})
        if VariableIdx ==1
            chART.plot.vertical_text(BandLabels{BandIdx}, .2, .5, PlotProps)
        end

        if BandIdx == 1
            title(Variables{VariableIdx})
        end
    end
end
legend({'>20', '<20'})


chART.save_figure('AgeByCycle.svg', ResultsFolder, PlotProps)


%% age-match bandwidths

Metadata(Metadata.R_PeakAmplitude_Iota<AmplitudeThreshold | isnan(Metadata.R_PeakAmplitude_Iota), :) = [];
MetadataUnique = unique_metadata(Metadata);


[MetadataBB, MetadataNB] = match_participants(MetadataUnique, MetadataUnique.R_PeakBandwidth_Iota>SplitBandwidthValue, false, 5);


fprintf('Matched broad-band group: Np = %d, age %.2f +/- %.2f years (mean +/- SD)\n', ...
    height(MetadataBB), mean(MetadataBB.Age, 'omitnan'), std(MetadataBB.Age, 'omitnan'));
fprintf('Matched narrow-band group: Np = %d, age %.2f +/- %.2f years (mean +/- SD)\n', ...
    height(MetadataNB), mean(MetadataNB.Age, 'omitnan'), std(MetadataNB.Age, 'omitnan'));

% matched participants

CycleDataMatched = CycleData(ismember(CycleData.Participant, [MetadataBB.Participant; MetadataNB.Participant]), :);
[~, ~, CycleDataMatched.SessionUnique] = unique(CycleDataMatched.SessionUnique);

% CycleDataMatched = CycleData;

Colors = [chART.color_picker(1, '', 'blue'); chART.color_picker(1, '', 'yellow')];
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 0;
PlotProps.Axes.labelPadding = 0;
PlotProps.Axes.yPadding = 0;
PlotProps.Figure.Padding = 10;
PlotProps.Scatter.Alpha = .6;
Type = 'CustomPower_';
Variables = {'CycleIdx', 'REMDur', 'meanREMDur'};

Grid = [1, numel(Variables)];
BandIdx = find(strcmp(BandLabels, 'Iota'));

XLabels = {'#', 'min', 'min'};

figure('Units','centimeters','Position',[0 0 14 6])
    for VariableIdx = 1:numel(Variables)

        X = CycleDataMatched.(Variables{VariableIdx});
        Y = CycleDataMatched.([Type, BandLabels{BandIdx}]);

        chART.sub_plot([], Grid, [1, VariableIdx], [], true, '', PlotProps);
        plot_scattercloud(CycleDataMatched, Variables{VariableIdx}, [Type, BandLabels{BandIdx}], PlotProps, 'Bandwidth', false, Colors)
       legend off
        xlabel(XLabels{VariableIdx})


            title(Variables{VariableIdx})
    end

legend({'Broad', 'Narrow'})

chART.save_figure('BandwidthByCycleControlAge.svg', ResultsFolder, PlotProps)



%%

figure
hold on
for SessionIdx = 1:max(CycleDataMatched.SessionUnique)

    Indexes = find(CycleDataMatched.SessionUnique==SessionIdx);

    if isempty(Indexes) || numel(Indexes)<2
        continue
    end
    Cycles = CycleDataMatched.CustomPower_Iota(Indexes);
    % Cycles = CycleDataMatched.REMDur(Indexes);
    BW = CycleDataMatched.Bandwidth(Indexes(1));
    if strcmp(BW, 'Broad')
        continue
        Color = chART.color_picker(1);
    else
Color = chART.color_picker(1, '', 'yellow');
    end
    plot(1:nnz(Indexes), Cycles, 'Color', [Color])

end


%%
figure('Units','centimeters','Position',[0 0 10 10])
scatter(CycleDataMatched.REMDur, CycleDataMatched.CustomPower_Iota, 20, CycleDataMatched.CycleIdx, 'filled')
colormap(PlotProps.Color.Maps.Linear)
colorbar
clim([1 6])


%% iota by cycle, only nights with at least 4 cycles

Cycle4Nights = CycleData(CycleData.CycleIdx == 4, {'Participant', 'Session'});
Cycle4Nights = unique(Cycle4Nights);
ReduxCycleData = innerjoin(CycleData, Cycle4Nights, 'Keys', {'Participant', 'Session'});
[~, ~, ReduxCycleData.SessionUnique] = unique(ReduxCycleData.SessionUnique);
ReduxCycleData.Participant = categorical(ReduxCycleData.Participant);
ReduxCycleData.SessionUnique = categorical(ReduxCycleData.SessionUnique);

BroadData = ReduxCycleData(strcmp(ReduxCycleData.Bandwidth, 'Broad'), :);
NarrowData = ReduxCycleData(strcmp(ReduxCycleData.Bandwidth, 'Narrow'), :);

BroadModel = fitlme(BroadData, 'CustomPower_Iota ~ CycleIdx + R_PeakAmplitude_Iota + (1|Participant) + (1|Participant:SessionUnique)');
NarrowModel = fitlme(NarrowData, 'CustomPower_Iota ~ CycleIdx + R_PeakAmplitude_Iota + (1|Participant) +  (1|Participant:SessionUnique)');

BroadBeta = BroadModel.Coefficients.Estimate(strcmp(BroadModel.Coefficients.Name, 'CycleIdx'));
NarrowBeta = NarrowModel.Coefficients.Estimate(strcmp(NarrowModel.Coefficients.Name, 'CycleIdx'));

BroadColor = chART.color_picker(1, '', 'blue');
NarrowColor = chART.color_picker(1, '', 'yellow');
CycleRange = min(ReduxCycleData.CycleIdx):max(ReduxCycleData.CycleIdx);

figure('Units','centimeters','Position',[0 0 10 8])
hold on

for SessionIdx = 1:max(double(ReduxCycleData.SessionUnique))
    Indexes = find(double(ReduxCycleData.SessionUnique) == SessionIdx);

    if isempty(Indexes) || numel(Indexes) < 2
        continue
    end

    X = ReduxCycleData.CycleIdx(Indexes);
    Y = ReduxCycleData.CustomPower_Iota(Indexes);
    BW = ReduxCycleData.Bandwidth{Indexes(1)};

    if strcmp(BW, 'Broad')
        Color = BroadColor;
    else
        Color = NarrowColor;
    end

    patch('XData', X, 'YData', Y, ...
        'FaceColor', 'none', ...
        'EdgeColor', Color, ...
        'EdgeAlpha', .2, ...
        'LineWidth', .5, ...
        'HandleVisibility', 'off');
end

BroadMean = nan(size(CycleRange));
NarrowMean = nan(size(CycleRange));
for CycleIdx = CycleRange
    BroadMean(CycleIdx - CycleRange(1) + 1) = mean(BroadData.CustomPower_Iota(BroadData.CycleIdx == CycleIdx), 'omitnan');
    NarrowMean(CycleIdx - CycleRange(1) + 1) = mean(NarrowData.CustomPower_Iota(NarrowData.CycleIdx == CycleIdx), 'omitnan');
end

plot(CycleRange, BroadMean, 'Color', BroadColor, 'LineWidth', 3, 'DisplayName', 'Broad')
plot(CycleRange, NarrowMean, 'Color', NarrowColor, 'LineWidth', 3, 'DisplayName', 'Narrow')

chART.set_axis_properties(PlotProps)
xlabel('CycleIdx')
ylabel('Iota Power')
xlim([CycleRange(1), CycleRange(end)])
xticks(CycleRange)
legend('Location', 'best')

YLim = ylim;
XLim = xlim;
dy = 0.08 * range(YLim);
TextX = XLim(1) + 0.03 * range(XLim);
TextY = YLim(2) - 0.05 * range(YLim);

NarrowString = replace(num2str(NarrowBeta, '%.2f'), '0.', '.');
BroadString = replace(num2str(BroadBeta, '%.2f'), '0.', '.');
text(TextX, TextY, ['beta=', NarrowString], ...
    'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'top', ...
    'Color', NarrowColor)
text(TextX, TextY-dy, ['beta=', BroadString], ...
    'FontName', PlotProps.Text.FontName, ...
    'FontSize', PlotProps.Text.AxisSize, ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'top', ...
    'Color', BroadColor)

chART.save_figure('IotaByCycle_Min4Cycles.svg', ResultsFolder, PlotProps)
