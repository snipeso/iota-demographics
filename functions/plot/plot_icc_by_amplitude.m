function plot_icc_by_amplitude(Metadata1, Metadata2, BandName, StageName, Color, PlotProps)

% Metadata1 and 2 are already row-matched tables, so don't worry about
% that.

% TODO: instead of Amp1, use mean between two amplitdes
Amplitudes1 = Metadata1.([StageName, '_PeakAmplitude_', BandName]);

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);

RM = isnan(Frequencies1) | isnan(Frequencies2);
Frequencies1(RM) = [];
Frequencies2(RM) = [];
Amplitudes1(RM) = [];


AmplitudeEdges = quantile(Amplitudes1, 0:0.06:1);
Classes = discretize(Amplitudes1, AmplitudeEdges);

nBins = numel(AmplitudeEdges)-1;


AllICC = nan(4, nBins); % one row is ICC, the other two are CI and p-value


% loop through bins


Matrix = [Frequencies1, Frequencies2];


% select matrix rows such that Amplitudes1 is within range of each bin

% calculate ICC for that 
[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix, 'A-1', .05);


% end loop

% apply fdr correction on p-values similar to applied in paired_ttest()
% function
fdr_bh();

% plot dots with error bars for each bin in Color.