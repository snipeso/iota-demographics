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
CacheName = 'PeriodicParameters_redux.mat';
% CacheName = 'PeriodicParameters_full.mat';
% CacheName = 'PeriodicParameters_redux_nin.mat';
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
YLims = [.5 25];

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*1.8 PlotProps.Figure.Width/2.5])

for ScoringIdx = 1:numel(ScoringIndexes)

    % sort rows by age so that the rarer adults come out on top
    PP = sortrows(AllPeriodicPeaks(AllPeriodicPeaks.Stage==ScoringIndexes(ScoringIdx)...
        & AllPeriodicPeaks.Amplitude>.1 &...
        AllPeriodicPeaks.Bandwidth>1, :), 'Age', 'descend'); % sort by age so that the rarer adults are on top
    PP = PP(ismember(PP.Session, 1), :);
    PlotProps.Scatter.Alpha = .3;

    chART.sub_plot([], Grid, [1, ScoringIdx], [], 1, '', PlotProps);
    Axes = plot_periodicpeaks(PP, XLim, YLims, CLims, true, PlotProps);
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
chART.plot.pretty_colorbar('Rainbow', CLims, 'Age', PlotProps)

chART.save_figure('PeaksByStage', ResultsFolder, PlotProps)



%% stage harmonics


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
    scatter(X, Y, S*50, 'filled', 'MarkerFaceAlpha', .2, 'MarkerFaceColor',Colors(StageIdx, :))

    chART.set_axis_properties(PlotProps)
    axis square
    xlabel('Sigma peak (Hz)')
    ylabel('Iota peak (Hz)')
    hold on
    plot(Bands.Sigma, Bands.Sigma*2, 'Color', [.5 .5 .5], 'LineWidth', 2)

    title([ScoringLabels{StageIdx}, ' (r=', num2str(round(corr(X, Y, 'rows', 'complete'), 2)), ')'])
end

chART.save_figure('Harmonic.svg', ResultsFolder, PlotProps)


%% correlation between sessions & amplitudes

[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Colorbar.Location = 'eastoutside';
Grid = [1 2];
figure('Units','centimeters', 'Position',[0 0 20 8]);
chART.sub_plot([], Grid, [1 1], [], true, 'A', PlotProps);
scatter(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 50, Metadata1.R_PeakAmplitude_Iota, 'filled', 'MarkerFaceAlpha', .7)
chART.set_axis_properties(PlotProps)
% colormap(flip(parula))
PlotProps.Color.Maps.Linear = flip(PlotProps.Color.Maps.Linear(1:200, :));
axis square
xlabel('Session 1 peak (Hz)')
ylabel('Session 2 peak (Hz)')
xlim(Bands.Iota)
ylim(Bands.Iota)
title(['r=', num2str(round(corr(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 'rows', 'complete'), 2))])
clim([.01 .2])

chART.plot.pretty_colorbar('Linear', [.01 .2], 'Peak amplitude', PlotProps);



chART.sub_plot([], Grid, [1 2], [], true, 'B', PlotProps);
PP = AllPeriodicPeaks(AllPeriodicPeaks.Stage==1, :);
scatter(PP.Frequency, PP.Amplitude, 'filled', 'MarkerFaceAlpha', .1, 'MarkerFaceColor',PlotProps.Color.Maps.Linear(end, :))
chART.set_axis_properties(PlotProps)
xlabel('Peak frequency (Hz)')
ylabel('Amplitude')
xlim([16 45])

chART.save_figure('AmplitudeByFrequency.png', ResultsFolder, PlotProps)



%% distribution of oscillations by age

BandLabels = fieldnames(Bands);
PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

Grid = [numel(BandLabels), numel(ScoringLabels)];
AgeBins = [0:5:60];
Labels = AgeBins(1:end-1)+diff(AgeBins)/2;
Red = chART.color_picker(1, '', 'red');
% all participants
ParticipantsByAge = tabulate(discretize(Metadata.Age, AgeBins));
ParticipantsByAge = ParticipantsByAge(:, 2);

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for ScoringIdx = 1:numel(ScoringLabels)

        % gather participants with oscillation
        IotaParticipants = Metadata(~isnan(Metadata.(strjoin({ScoringLabels{ScoringIdx},  'PeakFrequency', BandLabels{BandIdx}}, '_'))), :);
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
        xlim([3 60])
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



%% topographies by age

PlotProps = Parameters.PlotProps.Manuscript;
PlotProps.Axes.xPadding = 5;
PlotProps.Axes.yPadding = 5;

Age = 'Old';

MetadataSubset = Metadata;
PeriodicTopographiesTemp = PeriodicTopographies;
switch Age
    case 'Young'
        PeriodicTopographiesTemp(MetadataSubset.Age<18 | MetadataSubset.Age>30, :, :, :) = [];
        MetadataSubset(MetadataSubset.Age<18 | MetadataSubset.Age>30, :) = [];

    case 'Kids'
        PeriodicTopographiesTemp(MetadataSubset.Age>12, :, :, :) = [];
        MetadataSubset(MetadataSubset.Age>18, :) = [];

    case 'Teens'
        PeriodicTopographiesTemp(MetadataSubset.Age>18 | MetadataSubset.Age<12, :, :, :) = [];
        MetadataSubset(MetadataSubset.Age>18 | MetadataSubset.Age<12, :) = [];
    case 'Old'
        PeriodicTopographiesTemp(MetadataSubset.Age<30, :, :, :) = [];
        MetadataSubset(MetadataSubset.Age<30, :) = [];
    otherwise
        error('wrong age')
end


PlotProps = Parameters.PlotProps.Manuscript;


BandLabels = fieldnames(Bands);


Grid = [numel(ScoringLabels), numel(BandLabels)];

figure('Units','centimeters', 'Position',[0 0 PlotProps.Figure.Width+2 PlotProps.Figure.Width])

for BandIdx = 1:numel(BandLabels)
    for StageIdx = 1:numel(ScoringLabels)
        Label = ' ';
        if BandIdx==numel(BandLabels)
            Label = 'Log power';
        end

        Axes = chART.sub_plot([], Grid, [StageIdx, BandIdx], [], false, '', PlotProps);

        % % shift slightly
        % Axes.Units = 'pixels';
        % Axes.Position(2) = Axes.Position(2)-10;
        % Axes.Units = 'normalized';

        % plot periodic power
        Data = squeeze(PeriodicTopographiesTemp(:, :, StageIdx, BandIdx));
        Data(Data==0) = nan;
        N = nnz(~isnan(Data(:, 1)));
        Data = squeeze(mean(Data, 1, 'omitnan'));
        if all(isnan(Data))
            continue
        end
        chART.plot.eeglab_topoplot(Data, Chanlocs, [],  quantile(Data, [.01, 1]), Label, 'Linear', PlotProps)
        chART.plot.topo_corner_text(['N=',num2str(N)])
        colorbar off
        if BandIdx ==1
            chART.plot.vertical_text(ScoringLabels{StageIdx})
        end

        if StageIdx == 1
            title(BandLabels{BandIdx})
        end
    end
end

chART.save_figure(['Topographies', Age], ResultsFolder, PlotProps)



%% topographies by age

% Ages = [0 10; 10 12; 12 14; 14 16; 16 18; 18 22; 22 28; 28 40; 40 50; 50 75];
Ages = [0 15; 15 30; 30 75];

Grid = [numel(BandLabels), size(Ages, 1)];

for StageIdx = 1:numel(ScoringLabels)

    % figure('Units','normalized', 'Position',[0 0 1 1])
    figure('Units','centimeters', 'Position', [0 0 16 30])
    for AgeIdx = 1:size(Ages, 1)
        for BandIdx = 1:numel(BandLabels)
            Label = ' ';
            if BandIdx==numel(BandLabels)
                Label = 'Log power';
            end

            Axes = chART.sub_plot([], Grid, [BandIdx, AgeIdx], [], false, '', PlotProps);

            % plot periodic power
            Participants = Metadata.Age >= Ages(AgeIdx, 1) & Metadata.Age < Ages(AgeIdx, 2);
            Data = squeeze(PeriodicTopographies(Participants, :, StageIdx, BandIdx));
            Data(Data==0) = nan;
            N = nnz(~isnan(Data(:, 1)));
            Data = squeeze(mean(Data, 1, 'omitnan'));
            if all(isnan(Data))
                continue
            end
            chART.plot.eeglab_topoplot(Data, Chanlocs, [],  quantile(Data, [.01, 1]), Label, 'Linear', PlotProps)
            chART.plot.topo_corner_text(['N=',num2str(N)])
            colorbar off
            if AgeIdx ==1
                chART.plot.vertical_text(BandLabels{BandIdx})
            end

            if BandIdx == 1
                title([num2str(Ages(AgeIdx, 1)), '-' num2str(Ages(AgeIdx, 2)), ' y.o.'])
            end
        end
    end

    chART.save_figure(['Topographies_', ScoringLabels{StageIdx}], ResultsFolder, PlotProps)
end




%% bandwidth vs age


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

        Column = strjoin({ScoringLabels{StageIdx}, 'PeakBandwidth', BandLabels{BandIdx}}, '_');

        plot_scattercloud(Metadata, 'Age', Column, PlotProps, 'Adults', false, [3 70], [2 13])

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

        MetadataTemp = Metadata;
        MetadataTemp.(Column)( MetadataTemp.(Column) == 0) = nan;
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

        MetadataTemp = Metadata;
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

figure('Units','centimeters', 'Position', [0 0 PlotProps.Figure.Width*.86 PlotProps.Figure.Width/4])

for StageIdx = 1:numel(ScoringLabels)

    Column = strjoin({ScoringLabels{StageIdx}, 'Slope'}, '_');

    chART.sub_plot([], [1, numel(ScoringLabels)], [1, StageIdx], [], false, '', PlotProps);
    plot_scattercloud(Metadata, 'Age', Column, PlotProps, 'Adults', false, [3 70], [1.4 3.4])
    legend off
    title(ScoringLabels{StageIdx})
end

% chART.save_figure('Slopes', ResultsFolder, PlotProps)

