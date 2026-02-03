clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;


%%% paths
ResultsFolder = fullfile(Paths.Results, 'AllPeaks');
if ~exist(ResultsFolder,'dir')
    mkdir(ResultsFolder)
end


% load in analyses on preprocessed data
CacheName = 'PeriodicParameters.mat';
load(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'Metadata', ...
    'ScoringIndexes', 'ScoringLabels', 'Bands', 'Chanlocs', 'PeriodicTopographies')

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
AllPeriodicPeaks.Group(strcmp(AllPeriodicPeaks.Group, 'control')) = {'HC'};


%% plot scatter of detected peaks

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Scatter.Alpha = .1;
Grid = [1, numel(ScoringIndexes)+1];

XLim = [2 45];
CLims = [6 60];
YLims = [.5 20];
SLims = [.001 max(AllPeriodicPeaks.Amplitude)];

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*1.8 PlotProps.Figure.Width/2.5])

for ScoringIdx = 1:numel(ScoringIndexes)

    % sort rows by age so that the rarer adults come out on top
    PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(ScoringIdx) &...
        AllPeriodicPeaks.Session==1, ...
        :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;

    chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, '', PlotProps);
    Axes = plot_periodicpeaks(PP, XLim, YLims, SLims, CLims, true, PlotProps);
    colorbar off
    % Axes.Units = 'normalized';
    % Axes.Position(1) = Axes.Position(1)-.015; % move it a little bit
    % Axes.Position(3) = Axes.Position(3)+0.0629;
    title(ScoringLabels{ScoringIdx}, 'FontSize', PlotProps.Text.TitleSize)
    if ScoringIdx>1
        ylabel('')
    end
end

% PlotProps.Colorbar.Location = 'east';
chART.sub_plot([], Grid, [1, numel(ScoringLabels)+1], [], 1, '', PlotProps);
axis off
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps);

chART.save_figure('PeaksByStage', ResultsFolder, PlotProps)


%% just REM of kispi data 

XLim = [4 35];
CLims = [6 60];
YLims = [1 15];
PlotProps = Parameters.PlotProps.Manuscript;


figure('Units','centimeters', 'Position', [0 0 7 7])
% chART.sub_plot([], [1 1], [1 1], [], true, '', PlotProps)
  PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==0 &...
        AllPeriodicPeaks.Session==1 & AllPeriodicPeaks.Age < 30, ...
        :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;
    PP.Age = ones(size(PP, 1), 1)*5;
SLims = [.001 max(PP.Amplitude)];


    Axes = plot_periodicpeaks(PP, XLim, YLims, SLims, [3 30], true, PlotProps);
axis square
colorbar off
title('Wake peaks')
h = findobj(gca, 'Type', 'Scatter');
h(1).CData = chART.color_picker(1, '', 'black'); 

chART.save_figure('WakeExample', ResultsFolder, PlotProps)

%% stage harmonics

clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)];
figure('Units','centimeters', 'Position',[0 0 30 6]);

Colors = oscip.plot.get_stage_colors(ScoringIndexes);
for StageIdx = 1:numel(ScoringIndexes)
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);
    X=Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Sigma']);
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']);
    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota']))+.01;
    hold on
    plot(Bands.Sigma, Bands.Sigma*2, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .35, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    % calculate "residuals"
    residuals = Y - X*2;
    disp([ ScoringLabels{StageIdx}, ' <1 Hz: ' num2str(round(100*nnz(abs(residuals)<1)/numel(residuals))), '%'])
end

chART.save_figure('Harmonic.svg', ResultsFolder, PlotProps)

%% correlation iota peaks
clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)];
figure('Units','centimeters', 'Position',[0 0 30 6]);

for StageIdx = 1:numel(ScoringIndexes)
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);
    X =  Metadata.R_PeakFrequency_Iota;
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']);
    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakAmplitude_Iota']))+.01;
    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .35, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    % calculate "residuals"
    residuals = Y - X*2;
    disp([ ScoringLabels{StageIdx}, ' <1 Hz: ' num2str(round(100*nnz(abs(residuals)<1)/numel(residuals))), '%'])
end

chART.save_figure('AcrossSessions.svg', ResultsFolder, PlotProps)


%% correlation between sessions & amplitudes

[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 3];
figure('Units','centimeters', 'Position',[0 0 25 10]);
chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on
plot([25 45], [25 45], 'Color', [.5 .5 .5], 'LineWidth',1.5)
scatter(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 20, Metadata1.R_PeakAmplitude_Iota, 'filled', 'MarkerFaceAlpha', .7, 'MarkerEdgeColor',[.6 .6 .6], 'MarkerEdgeAlpha',.3)

chART.set_axis_properties(PlotProps)
% colormap(flip(parula))
PlotProps.Color.Maps.Linear = flip(PlotProps.Color.Maps.Linear);
axis square
xlabel('Session 1 peak (Hz)')
ylabel('Session 2 peak (Hz)')
% xlim(Bands.Iota)
% ylim(Bands.Iota)
xlim([25 40])
ylim([25 40])
title(['r=', num2str(round(corr(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 'rows', 'complete'), 2))])
clim([.1 .4])

chART.plot.pretty_colorbar('Linear', [.1 .4], 'Peak amplitude', PlotProps);


chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
PP = AllPeriodicPeaks(AllPeriodicPeaks.Stage==1, :);
scatter(PP.Frequency, PP.Amplitude, 'filled', 'MarkerFaceAlpha', .1, 'MarkerFaceColor',PlotProps.Color.Maps.Linear(end, :))
chART.set_axis_properties(PlotProps)
xlabel('Peak frequency (Hz)')
ylabel('Amplitude')
xlim([16 45])


chART.sub_plot([], Grid, [1 3], [], true, 'C', PlotProps);
Close = Metadata2.R_PeakFrequency_Iota < Metadata1.R_PeakFrequency_Iota+3 & Metadata2.R_PeakFrequency_Iota > Metadata1.R_PeakFrequency_Iota-3;
Small = Metadata1.R_PeakAmplitude_Iota < .1;
axis off
chART.sub_plot([], [2 3], [1 3], [], true, '', PlotProps);
histogram(Metadata1.R_PeakFrequency_Iota(Close&~Small), 24.1:1:40.1, 'EdgeColor','none', 'FaceColor',PlotProps.Color.Maps.Linear(end, :), 'FaceAlpha',.7)
hold on
histogram(Metadata1.R_PeakFrequency_Iota(~Small), 24.1:1:40.1, 'EdgeColor','k', 'FaceColor','none')
legend({'Correlated', 'Uncorrelated'})
set(legend, 'itemtokensize', [10 10])
box off
title('Real peaks (>.02)')


chART.sub_plot([], [2 3], [2 3], [], true, '', PlotProps);
histogram(Metadata1.R_PeakFrequency_Iota(Close&Small), 24.1:1:40.1, 'EdgeColor','none', 'FaceColor',PlotProps.Color.Maps.Linear(end, :), 'FaceAlpha',.7)
hold on
histogram(Metadata1.R_PeakFrequency_Iota(Small), 24.1:1:40.1, 'EdgeColor','k', 'FaceColor','none')
box off
title('Noise peaks (<.02)')

xlabel('Peak frequency (Hz)')
chART.save_figure('AmplitudeByFrequencyIota', ResultsFolder, PlotProps)


%% same for sigma
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 2];
figure('Units','centimeters', 'Position',[0 0 20 8]);
chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
hold on
plot([8 16], [8 16], 'Color', [.5 .5 .5], 'LineWidth',1.5)
scatter(Metadata1.N2_PeakFrequency_Alpha, Metadata2.N2_PeakFrequency_Alpha, 50, Metadata1.N2_PeakAmplitude_Alpha, 'filled', 'MarkerFaceAlpha', .5)
hold on
scatter(Metadata1.N2_PeakFrequency_Sigma, Metadata2.N2_PeakFrequency_Sigma, 50, Metadata1.N2_PeakAmplitude_Sigma, 'filled', 'MarkerFaceAlpha', .5)

chART.set_axis_properties(PlotProps)
% colormap(flip(parula))
PlotProps.Color.Maps.Linear = flip(PlotProps.Color.Maps.Linear(1:200, :));
axis square
xlabel('Session 1 peak (Hz)')
ylabel('Session 2 peak (Hz)')
% xlim(Bands.Iota)
% ylim(Bands.Iota)
xlim([8 16])
ylim([8 16])
title(['r=', num2str(round(corr(Metadata1.N2_PeakFrequency_Sigma, Metadata2.N2_PeakFrequency_Sigma, 'rows', 'complete'), 2))])
clim([.01 .2])

chART.plot.pretty_colorbar('Linear', [.01 .2], 'Peak amplitude', PlotProps);



chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
PP = AllPeriodicPeaks(AllPeriodicPeaks.Stage==1, :);
scatter(PP.Frequency, PP.Amplitude, 'filled', 'MarkerFaceAlpha', .1, 'MarkerFaceColor',PlotProps.Color.Maps.Linear(end, :))
chART.set_axis_properties(PlotProps)
xlabel('Peak frequency (Hz)')
ylabel('Amplitude')
xlim([16 45])

chART.save_figure('AmplitudeByFrequencyIota', ResultsFolder, PlotProps)



%% distribution of oscillations by age

MetadataUnique = Metadata(Metadata.Session==1, :);

BandLabels = fieldnames(Bands);
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

Grid = [numel(BandLabels), numel(ScoringLabels)];
AgeBins = [0:5:60];
Labels = AgeBins(1:end-1)+diff(AgeBins)/2;
Red = chART.color_picker(1, '', 'red');
% all participants
ParticipantsByAge = tabulate(discretize(MetadataUnique.Age, AgeBins));
ParticipantsByAge = ParticipantsByAge(:, 2);

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for ScoringIdx = 1:numel(ScoringLabels)

        % gather participants with oscillation
        IotaParticipants = MetadataUnique(~isnan(MetadataUnique.(strjoin({ScoringLabels{ScoringIdx},  'PeakFrequency', BandLabels{BandIdx}}, '_'))), :);
        IotaByAgeTable = tabulate(discretize(IotaParticipants.Age, AgeBins));
        IotaByAge = zeros(size(ParticipantsByAge));
        IotaByAge(1:size(IotaByAgeTable, 1)) = IotaByAgeTable(:, 2);

        % plot stacked bar plot of distribution of participants
        chART.sub_plot([], Grid, [BandIdx, ScoringIdx], [], true, '', PlotProps);
        chART.plot.stacked_bars([IotaByAge, ParticipantsByAge-IotaByAge], Labels, [], {BandLabels{BandIdx}, ['No ', BandLabels{BandIdx}]}, PlotProps, [0.4 0.4 0.4; .8 .8 .8])
        if ScoringIdx ==1
            ylabel(BandLabels{BandIdx}, 'FontWeight','bold')
        end
        if BandIdx == numel(BandLabels)
            xlabel('Age')
        end
        legend off
        % ylim([0 700])

        % plot simple line plot of percentage with iota
        yyaxis right
        Axes2 = gca;
        Axes2.YAxis(2).Color = Red;
        plot(Labels, 100*IotaByAge./ParticipantsByAge, '-o', 'MarkerFaceColor', Red, 'Color',Red, ...
            'HandleVisibility', 'off', 'LineWidth',1, 'MarkerSize',3)

        if ScoringIdx == numel(ScoringLabels)
            ylabel('%')
        end
        ylim([0 100])
        xlim([2 60])
        % StringLabels = string(Labels);
        % % StringLabels(end) = "+18";
        % xticks(1:numel(StringLabels))
        % xticklabels(StringLabels)
        box off
        chART.set_axis_properties(PlotProps)
        if BandIdx ==1
            title([ScoringLabels{ScoringIdx}])
        end
    end
end

chART.save_figure('DistributionByAge', ResultsFolder, PlotProps)






%% bandwidth vs age

MetadataUnique = Metadata(Metadata.Session==1, :);
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);
ConsistentSessions = Metadata2.R_PeakFrequency_Iota >= Metadata1.R_PeakFrequency_Iota-3 & Metadata2.R_PeakFrequency_Iota <= Metadata1.R_PeakFrequency_Iota +3;
MetadataConsistent = Metadata1(ConsistentSessions, :);

MetadataUnique.Adults = categorical(MetadataUnique.Age >= 18);
MetadataConsistent.Adults = categorical(MetadataConsistent.Age >= 18);

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Scatter.Alpha = .4;

BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for StageIdx = 1:numel(ScoringLabels)
    for BandIdx = 1:numel(BandLabels)

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Column = strjoin({ScoringLabels{StageIdx}, 'PeakBandwidth', BandLabels{BandIdx}}, '_');
        AmpColumn = strjoin({ScoringLabels{StageIdx}, 'PeakAmplitude', BandLabels{BandIdx}}, '_');
        MU = MetadataUnique;
        % MU = MetadataConsistent;    
        MU(MU.(AmpColumn)<.1, :) = [];

        plot_scattercloud(MU, 'Age', Column, PlotProps, 'Adults', false, [3 70], [0 30])

        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .3)
        end

        if BandIdx==numel(BandLabels) && StageIdx ==numel(ScoringLabels)
            A=2;
        else
            legend off
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        elseif StageIdx == numel(ScoringLabels)

            xlabel('Age')
        end
    end
end

chART.save_figure('Bandwidths', ResultsFolder, PlotProps)


%% amplitude vs age

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Scatter.Alpha = .4;

BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Column = strjoin({ScoringLabels{StageIdx}, 'PeakAmplitude', BandLabels{BandIdx}}, '_');

        MetadataTemp = MetadataUnique;
        MetadataTemp.(Column)( MetadataTemp.(Column) == 0) = nan;
        % MetadataTemp(MetadataTemp.(Column)<.1, :) = [];

        plot_scattercloud(MetadataTemp, 'Age', Column, PlotProps, 'Adults', false, [3 70])

        % Band = Bands.(BandLabels{BandIdx});
        % Data = AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(StageIdx) ...
        %     & AllPeriodicPeaks.Frequency>Band(1)& AllPeriodicPeaks.Frequency<Band(2), :);
        % plot_scattercloud(Data, 'Age', 'Amplitude', PlotProps, '', false, [3 70], [0 20])
        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .3)
        end

        if BandIdx==numel(BandLabels) && StageIdx ==numel(ScoringLabels)
            A=2;
        else
            legend off
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        elseif StageIdx == numel(ScoringLabels)

            xlabel('Age')
        end
    end
end

chART.save_figure('Amplitudes', ResultsFolder, PlotProps)


%% peak frequency vs age

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Scatter.Alpha = .4;

BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Column = strjoin({ScoringLabels{StageIdx}, 'PeakFrequency', BandLabels{BandIdx}}, '_');

        MetadataTemp = MetadataUnique;
        MetadataTemp.(Column)( MetadataTemp.(Column) == 0) = nan;
        YLims =  Bands.(BandLabels{BandIdx});
        YLims(2) = YLims(2)+.1*diff(YLims);
        plot_scattercloud(MetadataTemp, 'Age', Column, PlotProps, 'Adults', false, [3 70],YLims)
        YLims(2) = YLims(2)+.1*diff(YLims);
        ylim(YLims)
        % Data = AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(StageIdx) ...
        %     & AllPeriodicPeaks.Frequency>Band(1)& AllPeriodicPeaks.Frequency<Band(2), :);
        % plot_scattercloud(Data, 'Age', 'Amplitude', PlotProps, '', false, [3 70], [0 20])
        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .3)
        end

        if BandIdx==numel(BandLabels) && StageIdx ==numel(ScoringLabels)
            A=2;
        else
            legend off
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        elseif StageIdx == numel(ScoringLabels)

            xlabel('Age')
        end
    end
end

chART.save_figure('PeakFreq', ResultsFolder, PlotProps)




%% spindles

PlotProps = Parameters.PlotProps.Manuscript;

XLim = [3 45];
CLims = [10 60];
YLims = [.5 25];
Grid = [1, numel(ScoringIndexes)];


figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*1.8 PlotProps.Figure.Width/2.5])

for StageIdx = 1:numel(ScoringLabels)

    PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(StageIdx), :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP.Adults = (PP.Age >18);
    chART.sub_plot([], Grid, [1, StageIdx], [], 1, '', PlotProps);
    hold on
    histogram(PP.Frequency(PP.Adults & PP.Age>40), 1:1:50,  'FaceAlpha',.3,  'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'purple'))
    histogram(PP.Frequency(PP.Adults & PP.Age<40), 1:1:50,  'FaceAlpha',.4,  'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'green'))
    histogram(PP.Frequency(~PP.Adults), 1:1:50, 'FaceAlpha',.3, 'EdgeColor','none', 'FaceColor',chART.color_picker(1, '', 'orange'))
    box off
    xlabel('Frequency')
    xlim(XLim)
    title(ScoringLabels{StageIdx})
    ylim([0 140])
end
legend({'old adults', 'young adults', 'kids'})

chART.save_figure('Spindles', ResultsFolder, PlotProps)

% plot_scattercloud(PP, 'Frequency', 'BandWidth', PlotProps, 'Adults', false, [3 17])


%% peak frequency vs bandwith

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Scatter.Alpha = .4;

BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Column1 = strjoin({ScoringLabels{StageIdx}, 'PeakFrequency', BandLabels{BandIdx}}, '_');
        Column2 = strjoin({ScoringLabels{StageIdx}, 'PeakBandwidth', BandLabels{BandIdx}}, '_');

        MetadataTemp = Metadata;
        MetadataTemp.(Column1)( MetadataTemp.(Column1) == 0) = nan;
        YLims =  Bands.(BandLabels{BandIdx});
        YLims(2) = YLims(2)+.1*diff(YLims);
        plot_scattercloud(MetadataTemp, Column1, Column2, PlotProps, 'Adults', false, YLims, [2 12])
        YLims(2) = YLims(2)+.1*diff(YLims);
        xlim(YLims)
        % ylim([2 12])
        % Data = AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(StageIdx) ...
        %     & AllPeriodicPeaks.Frequency>Band(1)& AllPeriodicPeaks.Frequency<Band(2), :);
        % plot_scattercloud(Data, 'Age', 'Amplitude', PlotProps, '', false, [3 70], [0 20])
        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .3)
        end

        if BandIdx==numel(BandLabels) && StageIdx ==numel(ScoringLabels)
            A=2;
        else
            legend off
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        elseif StageIdx == numel(ScoringLabels)

            xlabel('Peak Frequency')
        end
    end
end

chART.save_figure('PeakFreqvsBandwidth', ResultsFolder, PlotProps)



%% periodic power vs age


Metadata.Adults = categorical(Metadata.Age >= 18);
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 30;
PlotProps.Scatter.Alpha = .4;

BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        Column = strjoin({ScoringLabels{StageIdx}, 'PeriodicPower', BandLabels{BandIdx}}, '_');

        plot_scattercloud(Metadata, 'Age', Column, PlotProps, 'Adults', false, [3 70], [-.1 .9])

        % Band = Bands.(BandLabels{BandIdx});
        % Data = AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(StageIdx) ...
        %     & AllPeriodicPeaks.Frequency>Band(1)& AllPeriodicPeaks.Frequency<Band(2), :);
        % plot_scattercloud(Data, 'Age', 'BandWidth', PlotProps, '', false, [3 70], [0 20])
        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx}, .3)
        end

        if BandIdx==numel(BandLabels) && StageIdx ==numel(ScoringLabels)
            A=2;
        else
            legend off
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        elseif StageIdx == numel(ScoringLabels)

            xlabel('Age')
        end
    end
end

chART.save_figure('PeriodicPower', ResultsFolder, PlotProps)



%% figure

MetadataUnique = Metadata(Metadata.Session==1, :);

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*.86 PlotProps.Figure.Width/4])

for StageIdx = 1:numel(ScoringLabels)

    Column = strjoin({ScoringLabels{StageIdx}, 'Exponent'}, '_');

    chART.sub_plot([], [1, numel(ScoringLabels)], [1, StageIdx], [], false, '', PlotProps);
    plot_scattercloud(MetadataUnique, 'Age', Column, PlotProps, 'Adults', false, [3 70], [1.2 3.4])
    legend off
    title(ScoringLabels{StageIdx})
end

chART.save_figure('Exponents.svg', ResultsFolder, PlotProps)


%%  all-in-one

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';

% MetadataUnique = Metadata(Metadata.Session==1, :);

[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);
ConsistentSessions = Metadata2.R_PeakFrequency_Iota >= Metadata1.R_PeakFrequency_Iota-3 & Metadata2.R_PeakFrequency_Iota <= Metadata1.R_PeakFrequency_Iota +3;
MetadataUnique = Metadata1(ConsistentSessions, :);

Amplitudes = MetadataUnique.R_PeakAmplitude_Iota;
SLims = [.001 max(Amplitudes)];
Amplitudes(Amplitudes<SLims(1)) = SLims(1); % artificially "clip" data
Amplitudes(Amplitudes>SLims(2)) = SLims(2);


figure('Units','centimeters','Position',[0 0 14 12])
scatter(MetadataUnique.Age, MetadataUnique.R_PeakBandwidth_Iota,  Amplitudes*100, MetadataUnique.R_PeakFrequency_Iota, ...
    'filled', 'MarkerFaceAlpha', .5)
chART.set_axis_properties(PlotProps)
xlabel('Age')
ylabel('Bandwidth (Hz)')

chART.plot.pretty_colorbar('Rainbow', Bands.Iota, 'Frequency (Hz)', PlotProps);

chART.save_figure('AllIota.svg', ResultsFolder, PlotProps)


%% presentation figures

PlotProps = Parameters.PlotProps.Manuscript;
Position = [0 0 6 6];

MetadataUnique = Metadata(Metadata.Session==1, :);

% age x frequency
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakFrequency_Iota', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeFrequency.svg', ResultsFolder, PlotProps)


% age x amplitude
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakAmplitude_Iota', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeAmplitude.svg', ResultsFolder, PlotProps)

% same but without the smallest peaks
MU = MetadataUnique;
MU(MU.R_PeakAmplitude_Iota<.1, :) = [];

figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MU, 'Age', 'R_PeakAmplitude_Iota', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeAmplitudeNoLow.svg', ResultsFolder, PlotProps)


% age x bandwidth
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MU, 'Age', 'R_PeakBandwidth_Iota', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeBandwidthNoLow.svg', ResultsFolder, PlotProps)


figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'R_PeakBandwidth_Iota', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeBandwidth.svg', ResultsFolder, PlotProps)


% age x exponent
figure('Units','centimeters', 'Position',Position)
plot_scattercloud(MetadataUnique, 'Age', 'N3_Exponent', PlotProps, 'Adults', false, [3 70])
legend off
xlabel('Age')
ylabel('Frequency (Hz)')
chART.save_figure('Iota_AgeBandwidth.svg', ResultsFolder, PlotProps)

%% correlate everything to age
clc
Variables = MetadataUnique.Properties.VariableNames;
Start = find(strcmp(Variables, 'N3_Exponent'));
Variables = Variables(Start:end-1);

R = nan(1, numel(Variables));

for RIdx = 1:numel(R)
    nRows = nnz(~(isnan(MetadataUnique.Age)|isnan(MetadataUnique{:, Variables{RIdx}})));
    if nRows < 20
        continue
    end
    MU = MetadataUnique;
    [R(RIdx)] = corr(MU.Age, MU{:, Variables{RIdx}}, 'rows','complete');
end

[~, Order] = sort(abs(R), 'descend');
Variables = Variables(Order);
R = R(Order);
for RIdx = 1:numel(R)
    if isnan(R(RIdx))
        continue
    end
    disp([Variables{RIdx}, ' r = ', num2str(round(R(RIdx), 2))])
end


%%

MetadataUnique = Metadata(Metadata.Session==1, :);
[MetadataPatients, MetadataControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Group, 'insomnia'));


%%

MetadataUnique = Metadata(Metadata.Session==1, :);
[MetadataPatients, MetadataControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Group, 'ADHD'));


%%

MetadataUnique = Metadata(Metadata.Session==1, :);
[MetadataPatients, MetadataControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Sex, 'f'));



%% how many by age

% AgeBins = [0:5:60];
AgeBins = [0:10:70];
Labels = AgeBins(1:end-1)+diff(AgeBins)/2;
MetadataUnique = Metadata(Metadata.Session==1, :);
MetadataUnique(~strcmp(MetadataUnique.Group, 'HC'), :) = [];
ScoringIdx = 5;
BandIdx = 6;
ParticipantsByAge = tabulate(discretize(MetadataUnique.Age, AgeBins));
ParticipantsByAge = ParticipantsByAge(:, 2);

% gather participants with oscillation
IotaParticipants = MetadataUnique(~isnan(MetadataUnique.(strjoin({ScoringLabels{ScoringIdx},  'PeakFrequency', BandLabels{BandIdx}}, '_'))), :);
IotaByAgeTable = tabulate(discretize(IotaParticipants.Age, AgeBins));
IotaByAge = zeros(size(ParticipantsByAge));
IotaByAge(1:size(IotaByAgeTable, 1)) = IotaByAgeTable(:, 2);

% plot stacked bar plot of distribution of participants
figure('Units','centimeters', 'Position',[0 0 8 7])

chART.plot.stacked_bars([IotaByAge, ParticipantsByAge-IotaByAge], Labels, [], {BandLabels{BandIdx}, ['No ', BandLabels{BandIdx}]}, PlotProps, [0.4 0.4 0.4; .8 .8 .8])
xlabel('Age')
ylabel('#')
legend off
ylim([0 160])

% plot simple line plot of percentage with iota
yyaxis right
Axes2 = gca;
Axes2.YAxis(2).Color = Red;
plot(Labels, 100*IotaByAge./ParticipantsByAge, '-o', 'MarkerFaceColor', Red, 'Color',Red, ...
    'HandleVisibility', 'off', 'LineWidth',2, 'MarkerSize',5)

ylabel('%')

ylim([0 100])
xlim([2 70])

box off
chART.set_axis_properties(PlotProps)

chART.save_figure('Iota_Age.svg', ResultsFolder, PlotProps)


%% Correlation with wake



clc

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 numel(ScoringIndexes)];
figure('Units','centimeters', 'Position',[0 0 25 6]);

Colors = oscip.plot.get_stage_colors(ScoringIndexes);
Colors(end, :) = Colors(end-1, :);
for StageIdx = 1:numel(ScoringIndexes)
    chART.sub_plot([], Grid, [1 StageIdx], [], true, '', PlotProps);


    X = Metadata.R_PeakFrequency_Iota;
    Y =  Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']);

    if StageIdx ==5 % last plot spot
        X = Metadata.W_PeakFrequency_Iota;
        Y =  Metadata.N1_PeakFrequency_Iota;
    end

    S =  mat2gray(Metadata.([ScoringLabels{StageIdx}, '_PeakFrequency_Iota']))+.001;
    hold on
    plot(Bands.Iota, Bands.Iota, 'Color', [.5 .5 .5], 'LineWidth', 2)

    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .3, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    ylabel([ScoringLabels{StageIdx}, ' iota peak (Hz)'])
    xlabel('R iota peak (Hz)')

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])

    xlim(Bands.Iota)
    ylim(Bands.Iota)
    % calculate "residuals"
    residuals = Y - X;
    disp([ ScoringLabels{StageIdx}, ' <1 Hz: ' num2str(round(100*nnz(abs(residuals)<1)/numel(residuals))), '%'])
end
title(['W vs N1' ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])
xlabel('W iota peak (Hz)')
ylabel('N1 iota peak (Hz)')

chART.save_figure('CorrIotaStages.svg', ResultsFolder, PlotProps)


%% beta vs iota

MetadataUnique = Metadata(Metadata.Session==1, :);
Variable2 = ~isnan(MetadataUnique.R_PeakFrequency_Iota); % has iota
Variable1 = ~isnan(MetadataUnique.R_PeakFrequency_Beta); % has iota

figure('Units','centimeters','Position',[0 0 10 12])
sankey_haves_havenots(Variable1, Variable2,  'beta',  'iota',  PlotProps)

chART.save_figure('BetaVSIota.svg', ResultsFolder, PlotProps)

%%
MetadataUnique = Metadata(Metadata.Session==1, :);
Variable2 = ~isnan(MetadataUnique.W_PeakFrequency_Iota); % has iota
Variable1 = ~isnan(MetadataUnique.R_PeakFrequency_Iota); % has iota

figure('Units','centimeters','Position',[0 0 10 12])
sankey_haves_havenots(Variable1, Variable2, 'R iota', 'W iota', PlotProps)

chART.save_figure('WvRiota.svg', ResultsFolder, PlotProps)


%%

[M1, M2] = match_sessions(Metadata, 1, 2);
% 
Variable2 = ~isnan(M1.R_PeakFrequency_Iota); % has iota
Variable1 = ~isnan(M2.R_PeakFrequency_Iota); % has iota

% Variable2 = ~isnan(M1.N2_PeakFrequency_Sigma); % has iota
% Variable1 = ~isnan(M2.N2_PeakFrequency_Sigma); % has iota

figure('Units','centimeters','Position',[0 0 10 12])
sankey_haves_havenots(Variable1, Variable2, 'S1 iota', 'S2 iota', PlotProps)

chART.save_figure('S1vS2iota.svg', ResultsFolder, PlotProps)

%%

close all

BandLabels = fieldnames(Bands);
MetadataUnique = Metadata(Metadata.Session==1, :);

for BandIdx = 1:numel(BandLabels)
% Cols =  {'N3_PeakAmplitude_', 'N2_PeakAmplitude_', 'N1_PeakAmplitude_', 'W_PeakAmplitude_', 'R_PeakAmplitude_'};
Cols =  {'N3_PeriodicPower_', 'N2_PeriodicPower_', 'N1_PeriodicPower_', 'W_PeriodicPower_', 'R_PeriodicPower_'};
Cols = append(Cols, BandLabels{BandIdx});
figure('Units','centimeters','Position',[0 0 6 6])
chART.plot.average_rows(MetadataUnique{:,Cols}, ScoringLabels, '', 'SD', PlotProps, chART.color_picker(1))
title(BandLabels{BandIdx})
chART.save_figure([BandLabels{BandIdx}, '.svg'], ResultsFolder, PlotProps)

end


%% correlate frequencies to each other

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Figure.Padding = 5;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

Cols = {'R_PeakFrequency_Theta', 'R_PeakFrequency_Beta', 'N2_PeakFrequency_Sigma', 'W_PeakFrequency_Alpha'};

Colors = oscip.plot.get_stage_colors([1 1 -2 0]);
MetadataUnique = Metadata(Metadata.Session==1, :);

Grid = [1, numel(Cols)];
figure('Units','centimeters','Position',[0 0 20 5])
for ColIdx = 1:numel(Cols)
chART.sub_plot([], Grid, [1, ColIdx], [], true, '', PlotProps);
 plot_scattercloud(MetadataUnique, 'R_PeakFrequency_Iota', Cols{ColIdx}, PlotProps, '', false, Bands.Iota)
xlabel('Iota peak (Hz)')

title(replace(Cols{ColIdx}, '_PeakFrequency_', ' '))
ylabel('Peak (Hz)')
h = findobj(gca, 'Type', 'Scatter');
h(1).MarkerFaceColor = Colors(ColIdx, :);
end

chART.save_figure('Iota vs Other Osci.svg', ResultsFolder, PlotProps)

