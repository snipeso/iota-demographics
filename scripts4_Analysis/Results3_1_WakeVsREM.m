% Wake iota vs REM iota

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
Heading = 'Wake iota vs REM iota';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);


%% Comparison between wake and REM sleep iota
WFreq = MetadataUnique.W_PeakFrequency_Iota;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR), 'N');
% Text for the paper
ResultsText(end+1, :) = {Heading, 'REM iota versus wake iota peak-frequency correlation', ['(', FragWRCorr, ')']};
fprintf('Wake vs REM iota peak frequency correlation (all peak pairs, between-subjects):\n  %s\n', FragWRCorr);

%% Comparison between wake and REM sleep iota frequency
% Split paired iota frequency differences by REM iota peak amplitude.
REMMinusWakeIota = RFreq - WFreq;
REMAmplitude = MetadataUnique.R_PeakAmplitude_Iota;
BelowThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude < AmplitudeThreshold;
AtOrAboveThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude >= AmplitudeThreshold;
AmplitudeGroups = {ValidWR, BelowThreshold, AtOrAboveThreshold};
AmplitudeLabels = {'All paired wake and REM iota peaks', ...
    sprintf('REM iota amplitude < %s pp', num_string(AmplitudeThreshold, 1)), ...
    sprintf('REM iota amplitude >= %s pp', num_string(AmplitudeThreshold, 1))};

fprintf('\nWake and REM iota peak frequency (mean +- SD, Hz):\n');
AmplitudeText = cell(1, 2);
for AmplitudeGroupIdx = 1:numel(AmplitudeGroups)
    InGroup = AmplitudeGroups{AmplitudeGroupIdx};
    Differences = REMMinusWakeIota(InGroup);
    fprintf('\n  %s (Np = %s)\n', ...
        AmplitudeLabels{AmplitudeGroupIdx}, n_string(nnz(InGroup)));
    fprintf('    Wake: %s Hz; REM: %s Hz\n', ...
        mean_sd_string(mean(WFreq(InGroup)), std(WFreq(InGroup))), ...
        mean_sd_string(mean(RFreq(InGroup)), std(RFreq(InGroup))));
    fprintf('    REM - wake: %s Hz; median: %s Hz\n', ...
        mean_sd_string(mean(Differences), std(Differences)), ...
        num_string(median(Differences)));
    SWR = [];
    rWR = NaN;
    pWR = NaN;
    if nnz(InGroup) >= 2
        [rWR, pWR] = corr(WFreq(InGroup), RFreq(InGroup));
        % paired_ttest computes Data2 - Data1, so pass wake first and REM second.
        SWR = paired_ttest(WFreq(InGroup), RFreq(InGroup), Stats);
        fprintf('    Paired test: %s\n', stat_fragment(SWR, 'NLabel', '', 'df', SWR.df));
    else
        fprintf('    Paired t-test unavailable: fewer than two participants.\n');
    end
    if AmplitudeGroupIdx > 1
        fprintf('    Wake vs REM frequency correlation: %s\n', ...
            corr_fragment(rWR, pWR, nnz(InGroup)));
    end

    % Text for the paper
    if AmplitudeGroupIdx == 1
        ResultsText(end+1, :) = {Heading, AmplitudeLabels{AmplitudeGroupIdx}, ...
            paired_frequency_text(Differences, SWR, false)};
    else
        AmplitudeText{AmplitudeGroupIdx-1} = amplitude_frequency_text( ...
            WFreq(InGroup), RFreq(InGroup), Differences, SWR, rWR, pWR, ...
            AmplitudeGroupIdx == 3, Stats.Alpha);
    end
end
ResultsText(end+1, :) = {Heading, 'Wake and REM iota frequency by REM peak amplitude', ...
    sprintf(['When dividing participants into those with low (< %s pp) or high amplitude REM iota peaks ' ...
    '(>= %s pp), %s %s'], num_string(AmplitudeThreshold, 1), num_string(AmplitudeThreshold, 1), ...
    AmplitudeText{1}, AmplitudeText{2})};

WFreq = MetadataUnique.W_PeakFrequency_Alpha;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR), 'N');
ResultsText(end+1, :) = {Heading, 'REM iota versus wake alpha peak-frequency correlation', ['(', FragWRCorr, ')']};
fprintf('Wake alpha vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);

N2Freq = MetadataUnique.N2_PeakFrequency_Sigma;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = ~isnan(MetadataUnique.N2_Power_Theta) & EnoughREM & isfinite(N2Freq) & isfinite(RFreq);
[rWR, pWR] = corr(N2Freq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR), 'N');
ResultsText(end+1, :) = {Heading, 'REM iota versus N2 sigma peak-frequency correlation', ['(', FragWRCorr, ')']};
fprintf('N2 sigma vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);


%%% wake iota peak presence by REM iota band: do upper-band (>= 35 Hz) REM
%%% iota peaks lose their wake counterpart more often than lower-band ones?
%%% Require enough data in both wake and REM before assessing peak absence.
UpperIotaInREM = isnan(MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35));
LowerIotaInREM = isnan(MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota < 35));

REMBandGroup = [ones(numel(UpperIotaInREM), 1); 2*ones(numel(LowerIotaInREM), 1)];
WakePeakMissing = [UpperIotaInREM(:); LowerIotaInREM(:)];
[ChiTbl, chi2WP, pWP] = crosstab(REMBandGroup, WakePeakMissing);
ORWP = NaN;
if all(size(ChiTbl) == [2 2])
    ORWP = (ChiTbl(1, 2) * ChiTbl(2, 1)) / (ChiTbl(1, 1) * ChiTbl(2, 2));
end
fprintf('\nWake iota peak absent by REM iota band (upper >= 35 Hz vs lower < 35 Hz):\n');
fprintf('  upper: %s absent / %s; lower: %s absent / %s\n', ...
    n_string(nnz(UpperIotaInREM)), n_string(numel(UpperIotaInREM)), ...
    n_string(nnz(LowerIotaInREM)), n_string(numel(LowerIotaInREM)));
fprintf('  chi2 = %s, p %s, OR = %s\n', num_string(chi2WP), p_relation_string(pWP), num_string(ORWP));

%%% wake peak frequency for those with an upper-band (>= 35 Hz) REM iota peak
UpperWFreq = MetadataUnique.W_PeakFrequency_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35);
UpperWFreq = UpperWFreq(isfinite(UpperWFreq));
fprintf('Wake iota peak frequency for subjects with REM iota peak >= 35 Hz:\n  %s Hz (Np = %s)\n', ...
    mean_sd_string(mean(UpperWFreq), std(UpperWFreq)), n_string(numel(UpperWFreq)));

UpperRAmp = MetadataUnique.R_PeakAmplitude_Iota(EnoughWake & EnoughREM & MetadataUnique.R_PeakFrequency_Iota >= 35);
UpperRAmp = UpperRAmp(isfinite(UpperRAmp));
fprintf('Wake iota peak frequency for subjects with REM iota peak >= 35 Hz:\n  %s pp (Np = %s)\n', ...
    mean_sd_string(mean(UpperRAmp), std(UpperRAmp)), n_string(numel(UpperRAmp)));


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Wake peak absent when REM iota is >=35 Hz', ...
    sprintf('%s (%s/%s)', pct_string(nnz(UpperIotaInREM)/numel(UpperIotaInREM)), ...
    n_string(nnz(UpperIotaInREM)), n_string(numel(UpperIotaInREM)))};
ResultsText(end+1, :) = {Heading, 'Wake peak absent when REM iota is <35 Hz', ...
    sprintf('%s (%s/%s)', pct_string(nnz(LowerIotaInREM)/numel(LowerIotaInREM)), ...
    n_string(nnz(LowerIotaInREM)), n_string(numel(LowerIotaInREM)))};
ResultsText(end+1, :) = {Heading, 'Comparison of wake peak absence', ...
    sprintf('(chi2 = %s, p %s, OR = %s, df = %s)', num_string(chi2WP), p_relation_string(pWP), ...
    num_string(ORWP), n_string((size(ChiTbl, 1)-1)*(size(ChiTbl, 2)-1)))};
ResultsText(end+1, :) = {Heading, 'Wake frequency when REM iota is >=35 Hz', ...
    sprintf('%s Hz (N = %s)', mean_sd_string(mean(UpperWFreq), std(UpperWFreq), 1), n_string(numel(UpperWFreq)))};
ResultsText(end+1, :) = {Heading, 'REM amplitude when REM iota is >=35 Hz', ...
    sprintf('%s pp (N = %s)', mean_sd_string(mean(UpperRAmp), std(UpperRAmp)), n_string(numel(UpperRAmp)))};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results3_1_WakeVsREM_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results3_1_WakeVsREM_results.mat'), ...
    'ResultsText', 'Parameters');

function Text = paired_frequency_text(Differences, SWR, IncludeMedian)
% The parenthetical passage to paste after "faster than in wake".
Text = sprintf('(mean %s SD diff: %s Hz', char(177), ...
    mean_sd_string(mean(Differences), std(Differences)));
if IncludeMedian
    Text = sprintf('%s; median diff: %s Hz', Text, num_string(median(Differences)));
end
if ~isempty(SWR)
    Text = sprintf('%s; %s).', Text, ...
        stat_fragment(SWR, 'NLabel', '', 'df', SWR.df));
else
    Text = [Text, '; paired t-test unavailable: fewer than two participants)'];
end
end

function Text = amplitude_frequency_text(WFreq, RFreq, Differences, SWR, rWR, pWR, IsHigh, Alpha)
% Project-specific prose stays here; the paired analysis is visible above.
if IsHigh
    Prefix = 'Vice versa, high-amplitude peaks were ';
else
    Prefix = 'low-amplitude peaks were ';
end
if isempty(SWR)
    Text = sprintf('%sunavailable for paired testing (Np = %s).', Prefix, n_string(numel(Differences)));
    return
end
if SWR.p < Alpha
    if SWR.mean_diff >= 0
        Comparison = 'significantly faster in REM sleep than in wake';
    else
        Comparison = 'significantly slower in REM sleep than in wake';
    end
else
    Comparison = 'not significantly different between REM sleep and wake';
end
Text = sprintf('%s%s (Wake: %s Hz; REM: %s Hz; difference: %s Hz; %s)', ...
    Prefix, Comparison, mean_sd_string(mean(WFreq), std(WFreq)), ...
    mean_sd_string(mean(RFreq), std(RFreq)), mean_sd_string(mean(Differences), std(Differences)), ...
    stat_fragment(SWR, 'NLabel', '', 'df', SWR.df));
MedianDifference = median(Differences);
if IsHigh && MedianDifference < 0
    Text = sprintf('%s, although with a slightly negative median of %s Hz', ...
        Text, num_string(MedianDifference, 1));
else
    Text = sprintf('%s with a median difference of %s Hz', Text, num_string(MedianDifference, 1));
end
if pWR < Alpha
    CorrelationText = 'and the two were significantly correlated with each other';
else
    CorrelationText = 'but the frequencies were uncorrelated';
end
Text = sprintf('%s, %s (%s).', Text, CorrelationText, corr_fragment(rWR, pWR, numel(Differences)));
end

function ReportText = display_paper_text(Heading, ResultsText)
Order = {'REM iota versus wake iota peak-frequency correlation', ...
    'REM iota versus wake alpha peak-frequency correlation', ...
    'REM iota versus N2 sigma peak-frequency correlation', ...
    'All paired wake and REM iota peaks', 'Wake and REM iota frequency by REM peak amplitude', ...
    'Wake peak absent when REM iota is >=35 Hz', 'Wake peak absent when REM iota is <35 Hz', ...
    'Comparison of wake peak absence', 'Wake frequency when REM iota is >=35 Hz', ...
    'REM amplitude when REM iota is >=35 Hz'};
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
ReportText = sprintf('%s\n%s', Heading, strjoin(Parts, newline));
section_header(Heading)
fprintf('%s\n', ReportText);
end
