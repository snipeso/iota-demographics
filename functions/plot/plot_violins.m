function plot_violins(Sigmoids, Metadata, Colors, PlotProps, Parameters)
% Plot violin distributions of sigmoid onset/outset times for Beta and Iota
% (split by bandwidth). Sigmoids is [nParticipants x 2 x 5], where band
% order is [Beta, Iota] and parameter 3 is the onset/outset time in minutes.

YLims = [-5 4];
BetaOnsets = squeeze(Sigmoids(:, 1, 3));
BroadbandOnsets = squeeze(Sigmoids(Metadata.Bandwidth==1, 2, 3));
NarrowbandOnsets = squeeze(Sigmoids(Metadata.Bandwidth==0, 2, 3));

chART.external.violin(BetaOnsets, 'x', [1 0], 'facecolor', Colors(1, :), 'edgecolor', 'none', 'mc', [], 'medc', Colors(1, :), 'plotlegend', false);
chART.external.violin(BroadbandOnsets, 'x', [2 0], 'facecolor', Colors(2, :), 'edgecolor', 'none', 'mc', [], 'medc', Colors(2, :), 'plotlegend', false);
chART.external.violin(NarrowbandOnsets, 'x', [3 0], 'facecolor', Colors(3, :), 'edgecolor', 'none', 'mc', [], 'medc', Colors(3, :), 'plotlegend', false);

xlim([.5 3.5])
xticks(1:3)
xticklabels({'Beta', 'Iota BB', 'Iota NB'})
chART.set_axis_properties(PlotProps)
box off

StatsBetavBroad   = paired_ttest(BetaOnsets(Metadata.Bandwidth==1),  BroadbandOnsets,  Parameters.Stats);
StatsBetavNarrow  = paired_ttest(BetaOnsets(Metadata.Bandwidth==0), NarrowbandOnsets, Parameters.Stats);
StatsBroadvNarrow = unpaired_ttest(BroadbandOnsets, NarrowbandOnsets, Parameters.Stats);

set(gca, 'Units', 'centimeters')
p_values = [StatsBetavBroad.p; StatsBroadvNarrow.p; StatsBetavNarrow.p];
X = [1 2; 2 3; 1 3];
plot_stars(p_values, X, PlotProps, YLims)
end
