
close all

VariableNames = {'Age', 'TradSleepOnset', 'SleepOnset', 'OnsetSpeed', 'OnsetRMSE', 'WakeExponent', 'N3Exponent', 'TransitionExponent'};

MetadataUnique = Metadata(Metadata.Session==1, :);

Table = MetadataUnique{:, VariableNames};


for VariableIdx = 1:numel(VariableNames)-2
for Variable2Idx = VariableIdx+1:numel(VariableNames)
    figure('Color','w')
    [R, p] = corr(Table(:, VariableIdx), Table(:, Variable2Idx), 'rows', 'complete');
    hold on
    scatter(Table(:, VariableIdx), Table(:, Variable2Idx), 'filled', 'MarkerFaceColor',chART.color_picker(1), 'MarkerFaceAlpha',.2)
    chART.set_axis_properties(Parameters.PlotProps.Manuscript)
    lsline
    title(['R = ', num2str(R, '%.2f'), '; p = ', num2str(p, '%.3f')])
    xlabel(VariableNames{VariableIdx})
    ylabel(VariableNames{Variable2Idx})
end
end


    [R, p] = corr(Table, 'rows', 'complete');

    figure('Units','centimeters', 'Position',[0 0 15 15], 'Color','w')
    chART.plot.grid_with_values(round(R, 2), VariableNames, [-1 1], 'Divergent', Parameters.PlotProps.Manuscript)


%%

close all

% [MetadataPatients, MetadataControls] = match_participants(Metadata, strcmp(Metadata.Group, 'ADHD'));
% [MetadataPatients, MetadataControls] = match_participants(Metadata, strcmp(Metadata.Group, 'insomnia'));

[MetadataPatients, MetadataControls] = match_participants(Metadata(Metadata.Age>18, :), strcmp(Metadata.Sex(Metadata.Age>18, :), 'f'), false);
% 
% MetadataPatients = Metadata(Metadata.Age <26, :);
% MetadataControls = Metadata(Metadata.Age>26, :);

for VariableIdx = 1:numel(VariableNames)
    
    X = MetadataControls.(VariableNames{VariableIdx});
    Y = MetadataPatients.(VariableNames{VariableIdx});
    [h, p] = ttest2(X, Y);
     [D, N] = cohenD(X, Y, false);
    
    figure   
    hold on
    histogram(X)
    histogram(Y)
    title([ VariableNames{VariableIdx} ' (D = ', num2str(D, '%.2f'), '; p = ', num2str(p, '%.3f'), ')'])
end


%%


figure
hold on
histogram(Metadata.SleepOnset(ismember(Metadata.Dataset, Parameters.Datasets.NIN)), 0:.2:3)
histogram(Metadata.SleepOnset(ismember(Metadata.Dataset, Parameters.Datasets.KISPI)), 0:.2:3)
histogram(Metadata.SleepOnset(strcmp(Metadata.Dataset, 'ercp')), 0:.2:3)


%%


MetadataClean = Metadata(Metadata.OnsetRMSE < 0.2, :);


VariableNames = {'Age', 'SleepOnset', 'OnsetSpeed', 'WakeExponent', 'N3Exponent', 'OnsetRMSE', 'TransitionExponent', 'TradSleepOnset'};



Table = MetadataClean{:, VariableNames};


for VariableIdx = 1:numel(VariableNames)-2
for Variable2Idx = VariableIdx+1:numel(VariableNames)
    figure
    [R, p] = corr(Table(:, VariableIdx), Table(:, Variable2Idx), 'rows', 'complete');
    hold on
    scatter(Table(:, VariableIdx), Table(:, Variable2Idx), 'filled', 'MarkerFaceColor',chART.color_picker(1), 'MarkerFaceAlpha',.2)
    lsline
    title(['R = ', num2str(R, '%.2f'), '; p = ', num2str(p, '%.3f')])
    xlabel(VariableNames{VariableIdx})
    ylabel(VariableNames{Variable2Idx})
end
end

%%

Colors = chART.color_picker([2, 2]);
figure
hold on

histogram(Metadata.N3Exponent(Metadata.Age>18), 0.5:.1:4, 'EdgeColor','none','FaceColor',Colors(1, :, 1))

histogram(Metadata.WakeExponent(Metadata.Age>18),  0.5:.1:4, 'EdgeColor','none','FaceColor',Colors(1, :, 2))

histogram(Metadata.N3Exponent(Metadata.Age<18), 0.5:.1:4, 'FaceColor',Colors(2, :, 1))
histogram(Metadata.WakeExponent(Metadata.Age<18),  0.5:.1:4,'FaceColor',Colors(2, :, 2))

legend({'N3 adults', 'w adults', 'N3 kids', 'w kids'})


%%

close all
VariableNames = {'Age', 'SleepOnset', 'OnsetSpeed', 'WakeExponent', 'N3Exponent', 'OnsetRMSE', 'TransitionExponent', 'TradSleepOnset'};

[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);

for VariableIdx = 1:numel(VariableNames)
    
    X = Metadata1.(VariableNames{VariableIdx});
    Y = Metadata2.(VariableNames{VariableIdx});
    [R, p] = corr(X, Y, 'rows', 'complete');
    
    figure   
    hold on
    scatter(X, Y, 'filled', 'MarkerFaceAlpha', .3)
    lsline
    title([ VariableNames{VariableIdx} ' (R = ', num2str(R, '%.2f'), '; p = ', num2str(p, '%.3f'), ')'])
end
