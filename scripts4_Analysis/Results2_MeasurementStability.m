% Iota stability across measurements

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Optional output-folder override.
if exist('ResultsTextOutputFolder', 'var')
    StatsResultsFolder = check_folder(ResultsTextOutputFolder);
else
    ResultsTextOutputFolder = StatsResultsFolder;
end
ResultsText = {};
Heading = 'Iota stability across measurements';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);


%% Peak amplitudes of wake alpha, N2 sigma and REM iota

WakeAlphaAmplitude = Metadata.W_PeakAmplitude_Alpha(~isnan(Metadata.W_Power_Theta));
disp(['W alpha: ', mean_sd_string(mean(WakeAlphaAmplitude, 'omitnan'), std(WakeAlphaAmplitude, 'omitnan')), ' pp'])
disp(['N2 sigma: ', mean_sd_string(mean(Metadata.N2_PeakAmplitude_Sigma, 'omitnan'), std(Metadata.N2_PeakAmplitude_Sigma, 'omitnan')), ' pp'])
disp(['R iota: ', mean_sd_string(mean(Metadata.R_PeakAmplitude_Iota, 'omitnan'), std(Metadata.R_PeakAmplitude_Iota, 'omitnan')), ' pp'])


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Wake alpha peak amplitude', ...
    sprintf('(mean %s SD: %s pp; N = %s recordings)', char(177), ...
    mean_sd_string(mean(WakeAlphaAmplitude, 'omitnan'), std(WakeAlphaAmplitude, 'omitnan')), ...
    n_string(nnz(~isnan(WakeAlphaAmplitude))))};
ResultsText(end+1, :) = {Heading, 'N2 sigma peak amplitude', ...
    sprintf('(%s pp; N = %s recordings)', ...
    mean_sd_string(mean(Metadata.N2_PeakAmplitude_Sigma, 'omitnan'), std(Metadata.N2_PeakAmplitude_Sigma, 'omitnan')), ...
    n_string(nnz(~isnan(Metadata.N2_PeakAmplitude_Sigma))))};
ResultsText(end+1, :) = {Heading, 'REM iota peak amplitude', ...
    sprintf('(%s pp; N = %s recordings)', ...
    mean_sd_string(mean(Metadata.R_PeakAmplitude_Iota, 'omitnan'), std(Metadata.R_PeakAmplitude_Iota, 'omitnan')), ...
    n_string(nnz(~isnan(Metadata.R_PeakAmplitude_Iota))))};


%% Inter-session reliability of peak frequency
IotaMatrix = [MetadataNight1.R_PeakFrequency_Iota, MetadataNight2.R_PeakFrequency_Iota];
IotaMatrix(any(isnan(IotaMatrix), 2), :) = [];
[iccIota, lowIota, upIota] = ICC(IotaMatrix, 'A-1', .05);
FragICCIota = icc_fragment(iccIota, [lowIota, upIota]);

SigmaMatrix = [MetadataNight1.N2_PeakFrequency_Sigma, MetadataNight2.N2_PeakFrequency_Sigma];
SigmaMatrix(any(isnan(SigmaMatrix), 2), :) = [];
[iccSigma, lowSigma, upSigma] = ICC(SigmaMatrix, 'A-1', .05);
FragICCSigma = icc_fragment(iccSigma, [lowSigma, upSigma]);
fprintf('ICC across two sessions, REM iota peak frequency:\n  %s\n', FragICCIota);
fprintf('ICC across two sessions, N2 sigma peak frequency (reference):\n  %s\n', FragICCSigma);


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Inter-session frequency reliability', ...
    sprintf('Across paired recordings, REM iota frequency reliability was %s (N = %s participants); N2 sigma frequency reliability was %s (N = %s participants).', ...
    FragICCIota, n_string(size(IotaMatrix, 1)), FragICCSigma, n_string(size(SigmaMatrix, 1)))};


%%% REM iota peak amplitude for peaks detected in only one of the two nights
%%% (the night-to-night mismatches behind Fig 3F). A peak counts as detected
%%% when its REM iota peak frequency is finite; for each participant with a
%%% peak in exactly one session, take the amplitude from the night it appeared.
RFreqN1 = MetadataNight1.R_PeakFrequency_Iota;
RFreqN2 = MetadataNight2.R_PeakFrequency_Iota;
EnoughBothNights = ~isnan(MetadataNight1.R_Power_Theta) & ~isnan(MetadataNight2.R_Power_Theta);
OnlyNight1 = EnoughBothNights & isfinite(RFreqN1) & isnan(RFreqN2);
OnlyNight2 = EnoughBothNights & isnan(RFreqN1) & isfinite(RFreqN2);
SinglePeakAmps = [MetadataNight1.R_PeakAmplitude_Iota(OnlyNight1); ...
    MetadataNight2.R_PeakAmplitude_Iota(OnlyNight2)];
SinglePeakAmps = SinglePeakAmps(isfinite(SinglePeakAmps));
nMismatch = nnz(OnlyNight1 | OnlyNight2);
nRepeatedParticipants = nnz(EnoughBothNights);
fprintf('\nREM iota peak amplitude for peaks detected in only one of two nights (Fig 3F):\n');
fprintf('  %s pp (Nr = %s peak-positive recordings; %s/%s = %s%% of participants have a peak in only one night)\n', ...
    mean_sd_string(mean(SinglePeakAmps), std(SinglePeakAmps)), n_string(numel(SinglePeakAmps)), ...
    n_string(nMismatch), n_string(nRepeatedParticipants), ...
    num2str(round(100 * nMismatch / nRepeatedParticipants, 1)));


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Peak in just one session: prevalence', ...
    sprintf('%s (%s/%s)', pct_string(nMismatch/nRepeatedParticipants), ...
    n_string(nMismatch), n_string(nRepeatedParticipants))};
ResultsText(end+1, :) = {Heading, 'Peak in just one session: average amplitude', ...
    sprintf('%s pp (N = %s recordings)', mean_sd_string(mean(SinglePeakAmps), std(SinglePeakAmps)), ...
    n_string(numel(SinglePeakAmps)))};


BandRange = 1.5;
IotaThresholds = [-inf .3 inf];
StageName = 'R';
BandName = 'Iota';
[Frequencies1, Frequencies2, Amplitudes, InRange, OutofRange] = frequency_consistency_data( ...
    MetadataNight1, MetadataNight2, StageName, BandName, BandRange, IotaThresholds);


% Descriptive percentages for the paper, using the original figure counts.
ResultsText = [ResultsText; frequency_agreement_text(Heading, InRange, OutofRange)];

%% Frequency stability across peak amplitudes
Metadata1 = MetadataNight1;
Metadata2 = MetadataNight2;
QuantileEdges = 0:0.1:1;
Amplitudes1 = Metadata1.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes2 = Metadata2.([StageName, '_PeakAmplitude_', BandName]);
Amplitudes  = mean([Amplitudes1(:), Amplitudes2(:)], 2, 'omitnan');

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName])(:);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName])(:);

RM = isnan(Frequencies1) | isnan(Frequencies2) | isnan(Amplitudes);
Frequencies1(RM) = [];
Frequencies2(RM) = [];
Amplitudes(RM)   = [];

if numel(Frequencies1) < 2 || numel(unique(Amplitudes)) < 2
    warning('plot_icc_by_amplitude:InsufficientData', ...
        'Not enough valid observations to calculate ICC by amplitude.')
    return
end

AmplitudeEdges = unique(quantile(Amplitudes, QuantileEdges));

Classes = discretize(Amplitudes, AmplitudeEdges);
nBins = numel(AmplitudeEdges) - 1;
BinCenters = AmplitudeEdges(1:end-1) + diff(AmplitudeEdges)/2;

AllICC = nan(3, nBins);
N = zeros(1, nBins);
Matrix = [Frequencies1, Frequencies2];

for BinIdx = 1:nBins
    Rows = Classes >= BinIdx;
    N(BinIdx) = nnz(Rows);
    if N(BinIdx) < 10;
        warning('not enough data for ICC')
        continue
    end
    [ICCValue, LowerCI, UpperCI] = ICC(Matrix(Rows, :), 'A-1', .05);
    AllICC(:, BinIdx) = [ICCValue; LowerCI; UpperCI];
end


% Text for the paper: report the original cumulative ICC curve values.
for BinIdx = 1:nBins
    ResultsText(end+1, :) = {Heading, 'Frequency ICC by amplitude quantile', ...
        sprintf('Above the %s amplitude quantile (lower edge %s pp), frequency reliability was %s (Np = %s).', ...
        num_string(QuantileEdges(BinIdx), 1), num_string(AmplitudeEdges(BinIdx)), ...
        icc_fragment(AllICC(1, BinIdx), AllICC(2:3, BinIdx)'), n_string(N(BinIdx)))};
end

%% Night-to-night correlations of iota peak properties

NightMeasures = {'PeakFrequency', 'PeakAmplitude', 'PeakBandwidth'};
for MeasureIdx = 1:numel(NightMeasures)
    Col = [StageName, '_', NightMeasures{MeasureIdx}, '_', BandName];
    X = MetadataNight1.(Col);
    Y = MetadataNight2.(Col);
    Valid = ~isnan(X) & ~isnan(Y);
    Xv = X(Valid);
    Yv = Y(Valid);
    if numel(Xv) > 2 && numel(unique(Xv)) > 1 && numel(unique(Yv)) > 1
        [R, p] = corr(Xv, Yv, 'Rows', 'complete');
        % Text for the paper
        ResultsText(end+1, :) = {Heading, 'Night-to-night peak-property correlations', ...
            sprintf('Iota %s across nights: %s.', NightMeasures{MeasureIdx}, corr_fragment(R, p, numel(Xv)))};
    end
end

% Text for the paper
ResultsText(end+1, :) = {Heading, 'Iota peak detected: percentage of recordings', ...
    pct_string(nnz(~isnan(Metadata.R_Power_Theta) & ~isnan(Metadata.R_PeakFrequency_Iota))/nnz(~isnan(Metadata.R_Power_Theta)))};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results2_MeasurementStability_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results2_MeasurementStability_results.mat'), ...
    'ResultsText', 'Parameters', 'iccIota', 'AllICC', 'InRange', 'OutofRange');

function [Frequencies1, Frequencies2, Amplitudes, InRange, OutofRange] = frequency_consistency_data( ...
    Metadata1, Metadata2, StageName, BandName, BandRange, IotaThresholds)
% Extracts session-pair frequencies, mean amplitudes, and per-bin match counts.

Frequencies1 = Metadata1.([StageName, '_PeakFrequency_', BandName]);
Frequencies2 = Metadata2.([StageName, '_PeakFrequency_', BandName]);
Amplitudes   = mean([Metadata1.([StageName, '_PeakAmplitude_', BandName]), ...
    Metadata2.([StageName, '_PeakAmplitude_', BandName])], 2, 'omitnan');
isMatch = abs(Frequencies2 - Frequencies1) <= BandRange;
valid   = isfinite(Frequencies1) & isfinite(Frequencies2);

nIotaBins  = numel(IotaThresholds) - 1;
InRange    = nan(nIotaBins, 1);
OutofRange = nan(nIotaBins, 1);
for BinIdx = 1:nIotaBins
    Subset = Amplitudes >= IotaThresholds(BinIdx) & Amplitudes < IotaThresholds(BinIdx+1);
    InRange(BinIdx)    = nnz(Subset & valid & isMatch);
    OutofRange(BinIdx) = nnz(Subset & valid & ~isMatch);
end
end

function ReportText = display_paper_text(Heading, ResultsText)
Parts = {};
PreviousSubheading = '';
for LineIdx = 1:size(ResultsText, 1)
    if ~strcmp(ResultsText{LineIdx, 2}, PreviousSubheading)
        Parts{end+1} = sprintf('\n--- %s ---\n', ResultsText{LineIdx, 2});
        PreviousSubheading = ResultsText{LineIdx, 2};
    end
    Parts{end+1} = ResultsText{LineIdx, 3};
end
ReportText = sprintf('%s\n%s', Heading, strjoin(Parts, newline));
section_header(Heading)
fprintf('%s\n', ReportText);
end

function Rows = frequency_agreement_text(Heading, InRange, OutofRange)
Rows = {};
for BinIdx = 1:numel(InRange)
    if BinIdx == 1; AmplitudeText = '< 0.3'; else; AmplitudeText = '>= 0.3'; end
    Rows(end+1, :) = {Heading, 'Peak-frequency agreement by mean amplitude', ...
        sprintf('%s of participants had iota peak frequencies within 1.5 Hz across two nights when mean amplitude was %s pp.', ...
        pct_string(InRange(BinIdx)/(InRange(BinIdx)+OutofRange(BinIdx))), AmplitudeText)};
end

end
