function mixed_model_topography(Models, ColorParameter, Coefficient, Chanlocs, CLims, PlotProps, ColorLabel)
% Plot a topography of a chosen coefficient extracted from per-channel
% mixed-effects models. Channels surviving Benjamini-Hochberg FDR
% correction at alpha=0.05 are highlighted.
%
% Models:         1 x nChannels cell array of LinearMixedModel objects.
% ColorParameter: which column of Model.Coefficients to plot ('Estimate', 'tStat').
% Coefficient:    name of the term to extract (e.g. 'Group_ADHD').

Alpha = .05;
nChannels = numel(Chanlocs);

if ~exist('ColorLabel', 'var') || isempty(ColorLabel)
    switch ColorParameter
        case 'tStat'
            ColorLabel = 't-values';
        case 'Estimate'
            ColorLabel = '\beta';
        otherwise
            ColorLabel = ColorParameter;
    end
end

PValue = nan(1, nChannels);
Effect = nan(1, nChannels);
for ChIdx = 1:nChannels
    Model = Models{ChIdx};
    RowIdx = strcmp(Model.Coefficients.Name, Coefficient);
    PValue(ChIdx) = Model.Coefficients.pValue(RowIdx);
    Effect(ChIdx) = Model.Coefficients.(ColorParameter)(RowIdx);
end

Sig = fdr_bh(PValue, Alpha, 'pdep');
Stats.sig = Sig;

if isempty(CLims)
    Max = max(abs([quantile(Effect, .01), quantile(Effect, .99)]));
    CLims = [-Max Max];
end

chART.plot.eeglab_topoplot(Effect, Chanlocs, Stats, CLims, ColorLabel, 'Divergent', PlotProps)
DF = Model.Coefficients.DF(1);
chART.plot.topo_corner_text(['df=', num2str(DF)], PlotProps)
end
