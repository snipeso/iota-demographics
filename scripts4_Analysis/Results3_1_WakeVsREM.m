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
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
% Text for the paper
ResultsText(end+1, :) = {Heading, 'Cross-stage peak-frequency correlations', ['REM iota and wake iota peak frequency: ', FragWRCorr, '.']};
fprintf('Wake vs REM iota peak frequency correlation (all peak pairs, between-subjects):\n  %s\n', FragWRCorr);

%% Comparison between wake and REM sleep iota frequency
SWR = paired_ttest(WFreq(ValidWR), RFreq(ValidWR), Stats);

% Text for the paper
ResultsText(end+1, :) = {Heading, 'Paired REM and wake frequency', ...
    sprintf('REM minus wake iota peak frequency: mean difference = %s Hz (%s).', ...
    num_string(SWR.mean_diff), stat_fragment(SWR, 'df', SWR.df))};

WFreq = MetadataUnique.W_PeakFrequency_Alpha;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
ResultsText(end+1, :) = {Heading, 'Cross-stage peak-frequency correlations', ['REM iota and wake alpha peak frequency: ', FragWRCorr, '.']};
fprintf('Wake alpha vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);

N2Freq = MetadataUnique.N2_PeakFrequency_Sigma;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = ~isnan(MetadataUnique.N2_Power_Theta) & EnoughREM & isfinite(N2Freq) & isfinite(RFreq);
[rWR, pWR] = corr(N2Freq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
ResultsText(end+1, :) = {Heading, 'Cross-stage peak-frequency correlations', ['REM iota and N2 sigma peak frequency: ', FragWRCorr, '.']};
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
ResultsText(end+1, :) = {Heading, 'Wake peak absence for high-frequency REM peaks', sprintf(['Among participants with REM iota >=35 Hz, %s (%s/%s) lacked a wake peak, versus %s (%s/%s) for REM iota <35 Hz ' ...
    '(chi2 = %s, p %s, OR = %s). Mean wake frequency in the high-frequency REM group was %s Hz; mean REM amplitude was %s pp.'], ...
    pct_string(nnz(UpperIotaInREM)/numel(UpperIotaInREM)), n_string(nnz(UpperIotaInREM)), n_string(numel(UpperIotaInREM)), ...
    pct_string(nnz(LowerIotaInREM)/numel(LowerIotaInREM)), n_string(nnz(LowerIotaInREM)), n_string(numel(LowerIotaInREM)), ...
    num_string(chi2WP), p_relation_string(pWP), num_string(ORWP), ...
    mean_sd_string(mean(UpperWFreq), std(UpperWFreq)), mean_sd_string(mean(UpperRAmp), std(UpperRAmp)))};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results3_1_WakeVsREM_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results3_1_WakeVsREM_results.mat'), ...
    'ResultsText', 'Parameters');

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
