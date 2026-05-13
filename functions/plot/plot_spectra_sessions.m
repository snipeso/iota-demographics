
function plot_spectra_sessions(Spectra, Frequencies, ScoringLabels, ScoringIndexes, PlotProps)

Colors = oscip.plot.get_stage_colors(ScoringIndexes);

hold on
for StageIdx = numel(ScoringLabels):-1:1
plot(Frequencies, squeeze(Spectra(StageIdx, :)), 'LineWidth', 2, 'Color',Colors(StageIdx, :))
end

chART.set_axis_properties(PlotProps);
xlabel('Frequency (Hz)')
ylabel('Periodic power (pp)')
legend(flip(ScoringLabels))
set(legend, 'itemtokensize', [10 10], 'FontSize', PlotProps.Text.LegendSize)
ylim([-.1 1.5])
end
