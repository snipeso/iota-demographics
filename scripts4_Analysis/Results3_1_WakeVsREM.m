% Wake iota vs REM iota

%% Parameters and shared metadata

Parameters = analysisParameters();
Paths = Parameters.Paths;
Stats = Parameters.Stats;
AmplitudeThreshold = Parameters.AmplitudeThreshold;
StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Wake iota vs REM iota';

load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique] = adjust_metadata(Metadata);
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);


%% Wake iota vs REM iota

ResultsText = {};
section_header(Heading)

% Comparison between wake and REM sleep iota
WFreq = MetadataUnique.W_PeakFrequency_Iota;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ResultsText(end+1, :) = {Heading, 'Participants with sufficient wake and REM data and a REM iota peak', ...
    sprintf('N = %s', n_string(nnz(EnoughWake & EnoughREM & isfinite(RFreq))))};
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
ResultsText(end+1, :) = {Heading, 'REM iota versus wake iota peak-frequency correlation', ['(', FragWRCorr, ')']};

% Comparison between wake and REM sleep iota frequency
% Split paired iota frequency differences by REM iota peak amplitude.
REMMinusWakeIota = RFreq - WFreq;
REMAmplitude = MetadataUnique.R_PeakAmplitude_Iota;
BelowThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude < AmplitudeThreshold;
AtOrAboveThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude >= AmplitudeThreshold;
AmplitudeGroups = {ValidWR, BelowThreshold, AtOrAboveThreshold};
AmplitudeLabels = {'All paired wake and REM iota peaks', ...
    sprintf('REM iota amplitude < %s pp', num_string(AmplitudeThreshold, 1)), ...
    sprintf('REM iota amplitude ≥ %s pp', num_string(AmplitudeThreshold, 1))};

for AmplitudeGroupIdx = 1:numel(AmplitudeGroups)
    InGroup = AmplitudeGroups{AmplitudeGroupIdx};
    Differences = REMMinusWakeIota(InGroup);
    SWR = [];
    rWR = NaN;
    pWR = NaN;
    if nnz(InGroup) >= 2
        [rWR, pWR] = corr(WFreq(InGroup), RFreq(InGroup));
        % paired_ttest computes Data2 - Data1, so pass wake first and REM second.
        SWR = paired_ttest(WFreq(InGroup), RFreq(InGroup), Stats);
    end

    if AmplitudeGroupIdx == 1
        ResultsText(end+1, :) = {Heading, AmplitudeLabels{AmplitudeGroupIdx}, ...
            sprintf('Wake peak frequency: %s Hz\nREM peak frequency: %s Hz\n%s', ...
            mean_sd_string(mean(WFreq(InGroup)), std(WFreq(InGroup)), 1), ...
            mean_sd_string(mean(RFreq(InGroup)), std(RFreq(InGroup)), 1), ...
            paired_frequency_text(Differences, SWR))};
        ResultsText(end+1, :) = {Heading, 'Median REM minus wake iota frequency difference', ...
            sprintf('%s Hz', num_string(median(Differences), 1))};
    else
        ResultsText(end+1, :) = {Heading, AmplitudeLabels{AmplitudeGroupIdx}, ...
            amplitude_frequency_text(WFreq(InGroup), RFreq(InGroup), Differences, SWR, rWR, pWR)};
    end
end

WFreq = MetadataUnique.W_PeakFrequency_Alpha;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
ResultsText(end+1, :) = {Heading, 'REM iota versus wake alpha peak-frequency correlation', ['(', FragWRCorr, ')']};

N2Freq = MetadataUnique.N2_PeakFrequency_Sigma;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = ~isnan(MetadataUnique.N2_Power_Theta) & EnoughREM & isfinite(N2Freq) & isfinite(RFreq);
[rWR, pWR] = corr(N2Freq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
ResultsText(end+1, :) = {Heading, 'REM iota versus N2 sigma peak-frequency correlation', ['(', FragWRCorr, ')']};

WakeAlphaFreq = MetadataUnique.W_PeakFrequency_Alpha;
REMAlphaFreq = MetadataUnique.R_PeakFrequency_Alpha;
ValidAlpha = EnoughWake & EnoughREM & isfinite(WakeAlphaFreq) & isfinite(REMAlphaFreq);
nAlphaPairs = nnz(ValidAlpha);
rAlpha = NaN;
pAlpha = NaN;
if nAlphaPairs >= 3
    [rAlpha, pAlpha] = corr(WakeAlphaFreq(ValidAlpha), REMAlphaFreq(ValidAlpha));
end
FragAlphaCorr = corr_fragment(rAlpha, pAlpha, nAlphaPairs);
ResultsText(end+1, :) = {Heading, 'REM alpha versus wake alpha peak-frequency correlation', ['(', FragAlphaCorr, ')']};


% wake iota peak presence by REM iota band: do upper-band (>= 35 Hz) REM
% iota peaks lose their wake counterpart more often than lower-band ones?
% Require enough data in both wake and REM before assessing peak absence.
UpperIotaInREM = isnan(MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35));
LowerIotaInREM = isnan(MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota < 35));

REMBandGroup = [ones(numel(UpperIotaInREM), 1); 2*ones(numel(LowerIotaInREM), 1)];
WakePeakMissing = [UpperIotaInREM(:); LowerIotaInREM(:)];
[ChiTbl, chi2WP, pWP] = crosstab(REMBandGroup, WakePeakMissing);
ORWP = NaN;
if all(size(ChiTbl) == [2 2])
    ORWP = (ChiTbl(1, 2) * ChiTbl(2, 1)) / (ChiTbl(1, 1) * ChiTbl(2, 2));
end
% wake peak frequency for those with an upper-band (>= 35 Hz) REM iota peak
UpperWFreq = MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35);
UpperWFreq = UpperWFreq(isfinite(UpperWFreq));
UpperRAmp = MetadataUnique.R_PeakAmplitude_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35);
UpperRAmp = UpperRAmp(isfinite(UpperRAmp));
ResultsText(end+1, :) = {Heading, 'Wake peak absent when REM iota is ≥ 35 Hz', ...
    sprintf('%s (%s/%s)', pct_string(nnz(UpperIotaInREM)/numel(UpperIotaInREM)), ...
    n_string(nnz(UpperIotaInREM)), n_string(numel(UpperIotaInREM)))};
ResultsText(end+1, :) = {Heading, 'Wake peak absent when REM iota is <35 Hz', ...
    sprintf('%s (%s/%s)', pct_string(nnz(LowerIotaInREM)/numel(LowerIotaInREM)), ...
    n_string(nnz(LowerIotaInREM)), n_string(numel(LowerIotaInREM)))};
ResultsText(end+1, :) = {Heading, 'Comparison of wake peak absence', ...
    sprintf('(chi2 = %s, p %s, OR = %s, N = %s)', num_string(chi2WP), p_relation_string(pWP), ...
    num_string(ORWP), n_string(sum(ChiTbl, 'all')))};
ResultsText(end+1, :) = {Heading, 'Wake frequency when REM iota is ≥ 35 Hz', ...
    sprintf('%s Hz (N = %s)', mean_sd_string(mean(UpperWFreq), std(UpperWFreq), 1), n_string(numel(UpperWFreq)))};
ResultsText(end+1, :) = {Heading, 'REM amplitude when REM iota is ≥ 35 Hz', ...
    sprintf('%s pp (N = %s)', mean_sd_string(mean(UpperRAmp), std(UpperRAmp)), n_string(numel(UpperRAmp)))};

ReportText = display_paper_text(Heading, ResultsText, AmplitudeLabels);
File = fopen(fullfile(StatsResultsFolder, 'Results3_1_WakeVsREM.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);

function Text = paired_frequency_text(Differences, SWR)
% The parenthetical passage to paste after "faster than in wake".
Text = sprintf('(mean %s SD diff: %s Hz', char(177), ...
    mean_sd_string(mean(Differences), std(Differences), 1));
if ~isempty(SWR)
    Text = sprintf('%s; %s)', Text, stat_fragment(SWR));
else
    Text = [Text, '; paired t-test unavailable: fewer than two participants)'];
end
end

function Text = amplitude_frequency_text(WFreq, RFreq, Differences, SWR, rWR, pWR)
if isempty(SWR)
    Text = sprintf('Paired t-test unavailable (N = %s)', n_string(numel(Differences)));
    return
end
Text = sprintf(['(Wake: %s Hz; REM: %s Hz; REM minus wake: %s Hz; %s)\n' ...
    'Median difference: %s Hz\nCorrelation: (%s)'], ...
    mean_sd_string(mean(WFreq), std(WFreq), 1), mean_sd_string(mean(RFreq), std(RFreq), 1), ...
    mean_sd_string(mean(Differences), std(Differences), 1), ...
    stat_fragment(SWR), num_string(median(Differences), 1), ...
    corr_fragment(rWR, pWR, numel(Differences)));
end

function ReportText = display_paper_text(Heading, ResultsText, AmplitudeLabels)
Order = {'Participants with sufficient wake and REM data and a REM iota peak', ...
    'REM iota versus wake iota peak-frequency correlation', ...
    'REM iota versus wake alpha peak-frequency correlation', ...
    'REM iota versus N2 sigma peak-frequency correlation', ...
    'REM alpha versus wake alpha peak-frequency correlation', ...
    AmplitudeLabels{1}, 'Median REM minus wake iota frequency difference', AmplitudeLabels{2:end}, ...
    'Wake peak absent when REM iota is ≥ 35 Hz', 'Wake peak absent when REM iota is <35 Hz', ...
    'Comparison of wake peak absence', 'Wake frequency when REM iota is ≥ 35 Hz', ...
    'REM amplitude when REM iota is ≥ 35 Hz'};
[~, Position] = ismember(ResultsText(:, 2), Order);
Position(Position == 0) = numel(Order) + 1;
[~, RowOrder] = sort(Position);
ResultsText = ResultsText(RowOrder, :);
Parts = {};
PreviousSubheading = '';
for LineIdx = 1:size(ResultsText, 1)
    if ~strcmp(ResultsText{LineIdx, 2}, PreviousSubheading)
        Parts{end+1} = sprintf('\n--- %s ---\n', ResultsText{LineIdx, 2});
        PreviousSubheading = ResultsText{LineIdx, 2};
    end
    Parts{end+1} = ResultsText{LineIdx, 3};
end
ReportBody = strjoin(Parts, newline);
ReportText = sprintf('%s\n%s', Heading, ReportBody);
fprintf('%s\n', ReportBody);
end
