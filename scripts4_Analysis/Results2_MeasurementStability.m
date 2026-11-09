% Statistics reported in the manuscript prose on iota measurement stability.
% Loads AllStagePeaksByBand.mat from Analysis3_DetectMaxPeaksByBand.
% Summarizes wake alpha, N2 sigma and REM iota peak amplitudes, REM iota
% detection rates, and the prevalence and amplitude of peaks detected on
% only one night. Reports agreement within 1.5 Hz by mean peak amplitude
% and frequency ICC(A,1) across paired nights for all valid iota peaks and
% for the subset with mean amplitude >= 0.3 pp.
% Prints manuscript results and saves TXT and MAT reports under Results/Stats.

%% Parameters and shared metadata

Parameters = analysisParameters();
Paths = Parameters.Paths;
StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Iota stability across measurements';

load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata')
[Metadata, ~, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');


%% Iota stability across measurements

ResultsText = {};
section_header(Heading)

% Peak amplitudes of wake alpha, N2 sigma and REM iota

PeakAmplitudes = [Metadata.W_PeakAmplitude_Alpha, Metadata.N2_PeakAmplitude_Sigma, Metadata.R_PeakAmplitude_Iota];
PeakAmplitudes(isnan(Metadata.W_Power_Theta), 1) = NaN;
AmplitudeLabels = {'Wake alpha peak amplitude', 'N2 sigma peak amplitude', 'REM iota peak amplitude'};
ConsoleLabels = {'W alpha', 'N2 sigma', 'R iota'};
for MeasureIdx = 1:numel(AmplitudeLabels)
    Amplitude = PeakAmplitudes(:, MeasureIdx);
    ValidAmplitude = ~isnan(Amplitude);
    Summary = mean_sd_string(mean(Amplitude, 'omitnan'), std(Amplitude, 'omitnan'));
    fprintf('%s: %s pp\n', ConsoleLabels{MeasureIdx}, Summary);

    nRecordings = nnz(ValidAmplitude);
    CountLabel = 'Np';
    if nRecordings > numel(unique(Metadata.Participant(ValidAmplitude)))
        CountLabel = 'Nr';
    end
    if MeasureIdx == 1
        Summary = sprintf('mean %s SD: %s', char(177), Summary);
    end
    ResultsText(end+1, :) = {Heading, AmplitudeLabels{MeasureIdx}, ...
        sprintf('(%s pp; %s = %s)', Summary, CountLabel, n_string(nRecordings))};
end


% Inter-session reliability of peak frequency

IotaMatrix = [MetadataNight1.R_PeakFrequency_Iota, MetadataNight2.R_PeakFrequency_Iota];
Amplitudes = mean([MetadataNight1.R_PeakAmplitude_Iota, MetadataNight2.R_PeakAmplitude_Iota], 2, 'omitnan');
Valid = all(isfinite(IotaMatrix), 2) & isfinite(Amplitudes);
IotaMatrix = IotaMatrix(Valid, :);
Amplitudes = Amplitudes(Valid);
[iccIota, lowIota, upIota] = ICC(IotaMatrix, 'A-1', .05);

% The prose compares all peaks with peaks whose mean amplitude is >= 0.3 pp.
HighAmplitude = Amplitudes >= .3;
[iccIotaHigh, lowIotaHigh, upIotaHigh] = ICC(IotaMatrix(HighAmplitude, :), 'A-1', .05);


ResultsText(end+1, :) = {Heading, 'Inter-session frequency reliability', ...
    sprintf('For mean peak amplitude >= 0.3 pp, REM iota frequency reliability was %s (Np = %s); including lower-amplitude peaks, reliability was %s (Np = %s).', ...
    icc_fragment(iccIotaHigh, [lowIotaHigh, upIotaHigh]), n_string(nnz(HighAmplitude)), ...
    icc_fragment(iccIota, [lowIota, upIota]), n_string(size(IotaMatrix, 1)))};


% REM iota peak amplitude for peaks detected in only one of the two nights
% (the night-to-night mismatches in Suppl. Fig. 2.1F). A peak counts as detected
% when its REM iota peak frequency is finite; for each participant with a
% peak in exactly one session, take the amplitude from the night it appeared.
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
fprintf('\nREM iota peak amplitude for peaks detected in only one of two nights (Suppl. Fig. 2.1F):\n');
fprintf('  %s pp (Np = %s; %s/%s = %s%% of participants have a peak in only one night)\n', ...
    mean_sd_string(mean(SinglePeakAmps), std(SinglePeakAmps)), n_string(numel(SinglePeakAmps)), ...
    n_string(nMismatch), n_string(nRepeatedParticipants), ...
    num2str(round(100 * nMismatch / nRepeatedParticipants, 1)));


ResultsText(end+1, :) = {Heading, 'Peak in just one session: prevalence', ...
    sprintf('%s (%s/%s)', pct_string(nMismatch/nRepeatedParticipants), ...
    n_string(nMismatch), n_string(nRepeatedParticipants))};
ResultsText(end+1, :) = {Heading, 'Peak in just one session: average amplitude', ...
    sprintf('%s pp (Np = %s)', mean_sd_string(mean(SinglePeakAmps), std(SinglePeakAmps)), ...
    n_string(numel(SinglePeakAmps)))};


% Peak-frequency agreement by mean amplitude

BandRange = 1.5;
IotaThresholds = [-inf .3 inf];
StageName = 'R';
BandName = 'Iota';
[~, ~, ~, InRange, OutofRange] = frequency_consistency_data( ...
    MetadataNight1, MetadataNight2, StageName, BandName, BandRange, IotaThresholds);


% Descriptive percentages for the paper, using the original figure counts.
ResultsText = [ResultsText; frequency_agreement_text(Heading, InRange, OutofRange)];


% Percentage of recordings with a detected iota peak

EnoughREM = ~isnan(Metadata.R_Power_Theta);
nRecordings = nnz(EnoughREM);
CountLabel = 'Np';
if nRecordings > numel(unique(Metadata.Participant(EnoughREM)))
    CountLabel = 'Nr';
end
ResultsText(end+1, :) = {Heading, 'Iota peak detected: percentage of recordings', ...
    sprintf('%s (%s = %s)', pct_string(nnz(EnoughREM & ~isnan(Metadata.R_PeakFrequency_Iota))/nRecordings), ...
    CountLabel, n_string(nRecordings))};

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results2_MeasurementStability.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results2_MeasurementStability_results.mat'), ...
    'ResultsText', 'Parameters', 'iccIota', 'lowIota', 'upIota', ...
    'iccIotaHigh', 'lowIotaHigh', 'upIotaHigh', 'InRange', 'OutofRange');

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
        sprintf('%s of participants (Np = %s) had iota peak frequencies within 1.5 Hz across two nights when mean amplitude was %s pp.', ...
        pct_string(InRange(BinIdx)/(InRange(BinIdx)+OutofRange(BinIdx))), ...
        n_string(InRange(BinIdx)+OutofRange(BinIdx)), AmplitudeText)};
end

end
