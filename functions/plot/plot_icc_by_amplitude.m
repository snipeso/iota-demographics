function plot_icc_by_amplitude(Metadata1, Metadata2, BandName, StageName, Color, PlotProps)

% Metadata1 and 2 are already row-matched tables, so don't worry about
% that.

Amplitudes1 = Metadata1.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes2 = Metadata2.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes = mean([Amplitudes1(:), Amplitudes2(:)], 2, 'omitnan');

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);

Frequencies1 = Frequencies1(:);
Frequencies2 = Frequencies2(:);

RM = isnan(Frequencies1) | isnan(Frequencies2) | isnan(Amplitudes);
Frequencies1(RM) = [];
Frequencies2(RM) = [];
Amplitudes(RM) = [];

if numel(Frequencies1) < 2 || numel(unique(Amplitudes)) < 2
    warning('plot_icc_by_amplitude:InsufficientData', ...
        'Not enough valid observations to calculate ICC by amplitude.')
    return
end

AmplitudeEdges = unique(quantile(Amplitudes, [0:0.15:1, 1]));
Classes = discretize(Amplitudes, AmplitudeEdges);

nBins = numel(AmplitudeEdges)-1;
BinCenters = AmplitudeEdges(1:end-1) + diff(AmplitudeEdges)/2;

AllICC = nan(7, nBins); % ICC, lower CI, upper CI, F, df1, df2, p
N = zeros(1, nBins);
Matrix = [Frequencies1, Frequencies2];

for BinIdx = 1:nBins
    Rows = Classes == BinIdx;
    N(BinIdx) = nnz(Rows);

    if N(BinIdx) < 2
        continue
    end

    [ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix(Rows, :), 'A-1', .05);
    AllICC(:, BinIdx) = [ICCValue; LowerCI; UpperCI; FValue; DF1; DF2; PValue];
end

PValuesFDR = nan(1, nBins);
Sig = false(1, nBins);
ValidP = ~isnan(AllICC(7, :));
if any(ValidP)
    [SigValid, ~, ~, PValuesFDRValid] = fdr_bh(AllICC(7, ValidP), .05, 'dep', 'no');
    Sig(ValidP) = SigValid;
    PValuesFDR(ValidP) = PValuesFDRValid;
end

ICCValues = AllICC(1, :);
LowerCI = AllICC(2, :);
UpperCI = AllICC(3, :);
LowerError = max(0, ICCValues - LowerCI);
UpperError = max(0, UpperCI - ICCValues);

hold on
errorbar(BinCenters, ICCValues, LowerError, UpperError, 'o', ...
    'Color', Color, ...
    'MarkerFaceColor', Color, ...
    'MarkerEdgeColor', Color, ...
    'LineWidth', PlotProps.Line.Width, ...
    'MarkerSize', PlotProps.Scatter.Size, ...
    'CapSize', 0)

if any(Sig)
    scatter(BinCenters(Sig), ICCValues(Sig), PlotProps.Scatter.Size, 'white', 'filled')
end

chART.set_axis_properties(PlotProps)
xlabel([BandName, ' peak amplitude'])
ylabel('Peak frequency ICC(A,1)')
xlim([AmplitudeEdges(1), AmplitudeEdges(end)])
ylim([0 1])
axis square

disp([BandName, ' ', StageName, ' ICC by amplitude: median ICC=', ...
    num2str(median(ICCValues, 'omitnan'), '%.2f'), '; bins=', num2str(nnz(ValidP)), ...
    '; FDR-significant bins=', num2str(nnz(Sig)), '; min FDR p=', ...
    num2str(min(PValuesFDR, [], 'omitnan'), '%.3f')])
