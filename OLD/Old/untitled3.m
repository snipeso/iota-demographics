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
        chART.plot.topo_corner_text(['N_r=',num2str(N)])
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