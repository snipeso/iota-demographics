function [FigureHandle, CLims] = plot_topography_grid(Topographies, Chanlocs, RowLabels, ColumnLabels, ConstantClims, Colormap, PlotProps, NTopographies, MarkChannels)
% plot_topography_grid Plot a grid of EEG topographies.
%
% Topographies must be Channel x Row x Column.
% NTopographies counts participants: callers select one map per participant.
% ConstantClims:
%   'col' -> one colorscale per column, colorbars on bottom
%   'row' -> one colorscale per row, colorbars on right
%   'all' -> one colorscale for the whole figure, one shared colorbar
%   ''    -> one colorscale per panel, no shared colorbar

arguments
    Topographies
    Chanlocs
    RowLabels
    ColumnLabels
    ConstantClims = ''
    Colormap = 'Linear'
    PlotProps = chART.load_plot_properties({'Manuscript', 'Iota'})
    NTopographies = []
    MarkChannels = []
end

nRows = numel(RowLabels);
nCols = numel(ColumnLabels);
Grid = [nRows, nCols];
TopoWidth = 4;
FigureSize = [TopoWidth*nCols+1, TopoWidth*nRows+1];


switch ConstantClims
    case 'col'
        Grid = [nRows+1, nCols];
        FigureSize(2) = TopoWidth*(nRows+1);
        PlotProps.Colorbar.Location = 'north';
        CLims = nan(nCols, 2);
        for ColIdx = 1:nCols
            Data = squeeze(Topographies(:, :, ColIdx));
            Data = Data(isfinite(Data));
            if isempty(Data); continue; end
            CLims(ColIdx, :) = quantile(Data, [.01 .99]);
        end
    case 'row'
        Grid = [nRows, nCols+1];
        FigureSize(1) = TopoWidth*(nCols+1);
        PlotProps.Colorbar.Location = 'west';
        CLims = nan(nRows, 2);
        for RowIdx = 1:nRows
            Data = squeeze(Topographies(:, RowIdx, :));
            Data = Data(isfinite(Data));
            if isempty(Data); continue; end
            CLims(RowIdx, :) = quantile(Data, [.01 .99]);
        end
    case 'all'
        Data = Topographies(isfinite(Topographies));
        if isempty(Data)
            CLims = [nan nan];
        else
            CLims = quantile(Data, [.01 .99]);
        end
        if nRows < nCols
            Grid = [nRows, nCols+1];
            FigureSize(1) = TopoWidth*(nCols+1);
            PlotProps.Colorbar.Location = 'west';
        else
            Grid = [nRows+1, nCols];
            FigureSize(2) = TopoWidth*(nRows+1);
            PlotProps.Colorbar.Location = 'north';
        end
    otherwise
        CLims = nan(nRows, nCols, 2);
        for RowIdx = 1:nRows
            for ColIdx = 1:nCols
                Data = squeeze(Topographies(:, RowIdx, ColIdx));
                Data = Data(isfinite(Data));
                if isempty(Data); continue; end
                CLims(RowIdx, ColIdx, :) = quantile(Data, [.01 .99]);
            end
        end
end

FigureHandle = figure('Units', 'centimeters', 'Position', [0 0 FigureSize]);

for ColIdx = 1:nCols
    for RowIdx = 1:nRows
        chART.sub_plot([], Grid, [RowIdx, ColIdx], [], false, '', PlotProps);
        Data = squeeze(Topographies(:, RowIdx, ColIdx));

        if all(isnan(Data))
            axis off
            continue
        end

        switch ConstantClims
            case 'col'
                CLim = CLims(ColIdx, :);
            case 'row'
                CLim = CLims(RowIdx, :);
            case 'all'
                CLim = CLims;
            otherwise
                CLim = squeeze(CLims(RowIdx, ColIdx, :))';
        end

        Marks = [];
        if ~isempty(MarkChannels)
            Marks = squeeze(MarkChannels(:, RowIdx, ColIdx));
        end

        chART.plot.eeglab_topoplot(Data, Chanlocs, Marks, CLim, '', Colormap, PlotProps)
        if ~isempty(NTopographies)
            chART.plot.topo_corner_text(['N_p=', num2str(NTopographies(RowIdx, ColIdx))], PlotProps)
        end
        colorbar off

        if ColIdx == 1
            chART.plot.vertical_text(RowLabels{RowIdx}, .15, .5, PlotProps)
        end
        if RowIdx == 1
            title(ColumnLabels{ColIdx});
        end
    end
end

switch ConstantClims
    case 'col'
        for ColIdx = 1:nCols
            chART.sub_plot([], Grid, [nRows+1, ColIdx], [], false, '', PlotProps);
            chART.plot.pretty_colorbar(Colormap, CLims(ColIdx, :), 'pp', PlotProps);
            axis off
        end
    case 'row'
        for RowIdx = 1:nRows
            chART.sub_plot([], Grid, [RowIdx, nCols+1], [], false, '', PlotProps);
            chART.plot.pretty_colorbar(Colormap, CLims(RowIdx, :), 'pp', PlotProps);
            axis off
        end
    case 'all'
        if nRows < nCols
            chART.sub_plot([], Grid, [nRows, nCols+1], [], false, '', PlotProps);
        else
            chART.sub_plot([], Grid, [nRows+1, nCols], [], false, '', PlotProps);
        end
        chART.plot.pretty_colorbar(Colormap, CLims, 'pp', PlotProps);
        axis off
end
