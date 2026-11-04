function plot_cumulative_peak_amplitudes(Metadata1, Metadata2, BandName, StageName, Range, PlotProps)

Amplitudes1 = Metadata1.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes1(isnan(Amplitudes1)) = 0; % set to 0 if no iota peak was found

%%% cumsum of amplitudes

% proportion of same peak frequency by amplitude
[Proportion, Amplitude] = ecdf(Amplitudes1);


% proportion that have a peak within 2 Hz
Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);

RM = isnan(Frequencies1) | isnan(Frequencies2);
Frequencies1(RM) = [];
Frequencies2(RM) = [];
Amplitudes1(RM) = [];

AmplitudeEdges = quantile(Amplitudes1, 0:0.06:1);
Classes = discretize(Amplitudes1, AmplitudeEdges);

nBins = numel(AmplitudeEdges)-1;

isMatch = abs(Frequencies2 - Frequencies1) <= Range;
valid = ~isnan(Classes) & ~isnan(isMatch);

Tot  = accumarray(Classes(valid), 1, [nBins 1], @sum, 0);
CloseMatch = accumarray(Classes(valid), isMatch(valid), [nBins 1], @sum, 0);

ProportionMatching = CloseMatch ./ Tot;
ProportionMatching(Tot==0) = NaN; 

ProportionMatching = ProportionMatching*100;

yyaxis("left")
plot(Amplitude, 100*Proportion, 'Color',chART.color_picker(1, '', 'gray'), 'LineWidth', 3);
set(gca, 'YColor', chART.color_picker(1, '', 'gray'))
chART.set_axis_properties(PlotProps)
ylabel('Cumulative percentage (%)');
ylim([0 100])

set(gca, 'XGrid', 'on', 'XTick', 0:.2:1.4, 'YGrid','on', 'YTick', 10:20:100)
set(gca, 'YColor', chART.color_picker(1, '', 'gray'))
yyaxis("right")


out = bootstrap_within_diff(Frequencies1, Frequencies2, 2);

plot([eps, AmplitudeEdges(end)], 100*[out.chanceLevel, out.chanceLevel], '--','Color', chART.color_picker(1, '', 'orange'), 'LineWidth', 1.4);

text(AmplitudeEdges(end), out.chanceLevel*100, 'chance   ', ...
    'HorizontalAlignment','right', ...
    'VerticalAlignment','bottom', 'Color', chART.color_picker(1, '', 'orange'));

hold on
X = AmplitudeEdges(1:end-1)+diff(AmplitudeEdges);
scatter(X, ProportionMatching, 'filled', 'MarkerFaceColor',chART.color_picker(1, '', 'orange'), 'MarkerFaceAlpha',.4);
ylim([0 100])
xlim([AmplitudeEdges(1), AmplitudeEdges(end)])

yhat = smooth(ProportionMatching, 20, 'rloess');
plot(X, yhat, '-r', 'LineWidth', 3, 'Color', chART.color_picker(1, '', 'orange'));
chART.set_axis_properties(PlotProps)

set(gca, 'YColor', chART.color_picker(1, '', 'orange'))
xlabel([BandName, ' peak amplitude']);
ylabel(['% congruent peaks (<', num2str(Range), ' Hz)']);
axis square
set(gca, 'XGrid', 'on', 'XTick', 0:.2:1.4, 'YGrid','on', 'YTick', 10:20:100)


disp([BandName, ' ', StageName, ' proportion in range: ', num2str(out.obsProp), '; chance = ', num2str(out.chanceLevel), ' (p=', num2str(out.p_ge), ')' ])

disp([BandName, ' ', StageName, ' median amplitude: ', num2str(median(Amplitudes1))])


Cutoff = X(dsearchn(yhat, 50));
disp(['50/50 chance of it being a ', lower(BandName), ' peak: ', num2str(Cutoff)])
title([StageName, ' (med=', num2str(round(median(Amplitudes1), 2)), '; 50/50=', num2str(round(Cutoff, 2)),')']);