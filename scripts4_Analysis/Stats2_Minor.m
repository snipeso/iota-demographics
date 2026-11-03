% These are all the little statistics that are mentioned throughout the
% paper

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

% Capture everything printed below into a txt file in the stats folder.
% diary keeps logging across the clc calls in the cells, so the file holds
% the full results text even though the command window gets cleared.
DiaryFile = fullfile(StatsResultsFolder, 'Stats2_Minor_output.txt');
if isfile(DiaryFile); delete(DiaryFile); end
diary(DiaryFile)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);

[MetadataUniqueMale, MetadataUniqueFemale] = match_participants(MetadataUnique(~isnan(MetadataUnique.R_PeakAmplitude_Iota), :), strcmp(MetadataUnique.Sex(~isnan(MetadataUnique.R_PeakAmplitude_Iota)), 'm'), false, 2);

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')
AllCycleData = adjust_cycle_data(AllCycleData, Metadata);
AllCycleDataAboveThreshold = AllCycleData;

for BandIdx = 1:numel(BandLabels)
     BandName = BandLabels{BandIdx};
    AllCycleDataAboveThreshold.(['CustomPower_' BandName])(AllCycleDataAboveThreshold.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold) = nan;
end

SigmoidData = load(fullfile(CacheDir, 'Transitions.mat'), 'SigmoidsIntoREM', 'SigmoidsOutofREM', 'MetadataUnique');

%%%%%%%%%%%%%%%%%%%%
%%% Section 3.1 Iota as a marker of REM sleep
clc
section_header('3.1 Iota as a marker of REM sleep')


%% oscillation amplitudes

WakeAlphaAmplitude = Metadata.W_PeakAmplitude_Alpha(~isnan(Metadata.W_Power_Theta));
disp(['W alpha: ', mean_sd_string(mean(WakeAlphaAmplitude, 'omitnan'), std(WakeAlphaAmplitude, 'omitnan')), ' pp'])
disp(['N2 sigma: ', mean_sd_string(mean(Metadata.N2_PeakAmplitude_Sigma, 'omitnan'), std(Metadata.N2_PeakAmplitude_Sigma, 'omitnan')), ' pp'])
disp(['R iota: ', mean_sd_string(mean(Metadata.R_PeakAmplitude_Iota, 'omitnan'), std(Metadata.R_PeakAmplitude_Iota, 'omitnan')), ' pp'])



%% comparison with previous proportions

load(fullfile(CacheDir, 'AverageStagePeaks.mat'), 'MatchHarmonics')
% Match power eligibility to the same recordings as the older-method peaks.
[HasMetadata, RowIdx] = ismember(MatchHarmonics.RecordingIndex, Metadata.RecordingIndex);
MatchHarmonics = MatchHarmonics(HasMetadata, :);
MetadataHarmonics = Metadata(RowIdx(HasMetadata), :);
disp(' ')
disp('____proprotions in wake REM compared to previous method_____')
MatchHarmonics.R_Frequency_Iota(MatchHarmonics.R_Frequency_Iota > 35) = nan; % TODO, add a bandwidth requirement, needs to save bandwdith in MatchHarmonics
MatchHarmonics.W_Frequency_Iota(MatchHarmonics.W_Frequency_Iota > 35) = nan;

HasPeak = ~isnan(MatchHarmonics.R_Frequency_Iota(MatchHarmonics.Age <= 14 & ~isnan(MetadataHarmonics.R_Power_Theta)));
disp(['Proportion REM iota < 14 y/o: ', num2str(nnz(HasPeak)/numel(HasPeak))])

HasPeak = ~isnan(MatchHarmonics.W_Frequency_Iota(MatchHarmonics.Age <= 14 & ~isnan(MetadataHarmonics.W_Power_Theta)));
disp(['Proportion wake iota < 14 y/o: ', num2str(nnz(HasPeak)/numel(HasPeak))])

%% proportions of broadband
disp(' ')
disp('____basic peak properties_____')

BandwidthLimit = Parameters.SplitBandwidthValue;

%%% proportion of narrowband peaks by age group, with a chi-squared test of
%%% narrow-vs-broad across age groups. Reported once for all detected peaks
%%% and once restricted to above-threshold peaks.
AgeGroupEdges = [0 20 40 inf];                   % young <=20, mid (20,40), old >=40
AgeGroupLabels = {'<=20 y', '20-40 y', '>=40 y'};
AgeGroup = discretize(MetadataUnique.Age, AgeGroupEdges); % 1/2/3 (NaN if age missing)

HasPeak = ~isnan(MetadataUnique.R_PeakBandwidth_Iota);
IsNarrow = MetadataUnique.R_PeakBandwidth_Iota < BandwidthLimit;
AboveThreshold = MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

PeakSets = {'all detected peaks', HasPeak; ...
    sprintf('peaks >= %.1f pp', AmplitudeThreshold), HasPeak & AboveThreshold};

for SetIdx = 1:size(PeakSets, 1)
    InSet = PeakSets{SetIdx, 2} & ~isnan(AgeGroup);
    fprintf('\nProportion narrowband (BW < %.1f Hz) by age group, %s:\n', ...
        BandwidthLimit, PeakSets{SetIdx, 1});
    for GroupIdx = 1:numel(AgeGroupLabels)
        InGroup = InSet & AgeGroup == GroupIdx;
        nNarrow = nnz(InGroup & IsNarrow);
        nTotal = nnz(InGroup);
        fprintf('  %s: narrow = %s / %s (%s)\n', AgeGroupLabels{GroupIdx}, ...
            n_string(nNarrow), n_string(nTotal), pct_string(nNarrow / max(nTotal, 1)));
    end
    [ChiTbl, chi2BW, pBW] = crosstab(AgeGroup(InSet), IsNarrow(InSet));
    dfBW = (size(ChiTbl, 1) - 1) * (size(ChiTbl, 2) - 1);
    fprintf('  chi2 = %s (df = %s), p %s; Np = %s\n', ...
        num_string(chi2BW), n_string(dfBW), p_relation_string(pBW), n_string(nnz(InSet)));
end

%% correlate wake and rem iota peak
WFreq = MetadataUnique.W_PeakFrequency_Iota;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
fprintf('Wake vs REM iota peak frequency correlation (all peak pairs, between-subjects):\n  %s\n', FragWRCorr);

% Split paired iota frequency differences by REM iota peak amplitude.
REMMinusWakeIota = RFreq - WFreq;
REMAmplitude = MetadataUnique.R_PeakAmplitude_Iota;
BelowThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude < AmplitudeThreshold;
AtOrAboveThreshold = ValidWR & isfinite(REMAmplitude) & REMAmplitude >= AmplitudeThreshold;
AmplitudeGroups = {BelowThreshold, AtOrAboveThreshold};
AmplitudeRelations = {'<', '>='};
for AmplitudeGroupIdx = 1:numel(AmplitudeGroups)
    InGroup = AmplitudeGroups{AmplitudeGroupIdx};
    rWR = NaN;
    pWR = NaN;
    if nnz(InGroup) >= 2
        [rWR, pWR] = corr(WFreq(InGroup), RFreq(InGroup));
    end
    fprintf('  REM iota amplitude %s %s pp, wake vs REM frequency correlation: %s\n', ...
        AmplitudeRelations{AmplitudeGroupIdx}, num_string(AmplitudeThreshold, 1), ...
        corr_fragment(rWR, pWR, nnz(InGroup)));
end

fprintf('\nWake and REM iota peak frequency (mean +- SD, Hz):\n');
for AmplitudeGroupIdx = 1:numel(AmplitudeGroups)
    InGroup = AmplitudeGroups{AmplitudeGroupIdx};
    Differences = REMMinusWakeIota(InGroup);
    fprintf('\n  REM iota amplitude %s %s pp (Np = %s)\n', ...
        AmplitudeRelations{AmplitudeGroupIdx}, num_string(AmplitudeThreshold, 1), ...
        n_string(nnz(InGroup)));
    fprintf('    Wake: %s; REM: %s\n', ...
        mean_sd_string(mean(WFreq(InGroup)), std(WFreq(InGroup))), ...
        mean_sd_string(mean(RFreq(InGroup)), std(RFreq(InGroup))));
    fprintf('    REM - wake: %s; median: %s\n', ...
        mean_sd_string(mean(Differences), std(Differences)), ...
        num_string(median(Differences)));
    if nnz(InGroup) < 2
        fprintf('    Paired t-test unavailable: fewer than two participants.\n');
        continue
    end
    % paired_ttest computes Data2 - Data1, so pass wake first and REM second.
    SWR = paired_ttest(WFreq(InGroup), RFreq(InGroup), Stats);
    fprintf('    Paired test: %s\n', stat_fragment(rmfield(SWR, 'N')));
end

WFreq = MetadataUnique.W_PeakFrequency_Alpha;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = EnoughWake & EnoughREM & isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
fprintf('Wake alpha vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);

N2Freq = MetadataUnique.N2_PeakFrequency_Sigma;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = ~isnan(MetadataUnique.N2_Power_Theta) & EnoughREM & isfinite(N2Freq) & isfinite(RFreq);
[rWR, pWR] = corr(N2Freq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
fprintf('N2 sigma vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);


ValidRFA = isfinite(MetadataUnique.R_PeakFrequency_Iota) & isfinite(MetadataUnique.R_PeakAmplitude_Iota);
[rRFA, pRFA] = corr(MetadataUnique.R_PeakFrequency_Iota, MetadataUnique.R_PeakAmplitude_Iota, 'rows', 'complete');
fprintf('REM iota peak frequency vs peak amplitude correlation (between-subjects):\n  %s\n', ...
    corr_fragment(rRFA, pRFA, nnz(ValidRFA)));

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




%% ICC of all data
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

%%% ICC of topography type across matched sessions (manual scoring, Figure 6).
% Load the manual topography scoring, pair each participant's two sessions with
% match_sessions, and assess test-retest reliability of the topography type.
% Drop 0 (no iota peak) and 10 (undefined peak) in either session, matching the
% topography-vs-age analysis in Stats3.
load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual')
[~, ~, ManualMetadataNight1, ManualMetadataNight2] = adjust_metadata(MetadataManual, 'Sessions');
TopoMatrix = [ManualMetadataNight1.TopoType, ManualMetadataNight2.TopoType];
TopoMatrix(any(isnan(TopoMatrix), 2) | any(ismember(TopoMatrix, [0 10]), 2), :) = [];
[iccTopo, lowTopo, upTopo] = ICC(TopoMatrix, 'A-1', .05);
FragICCTopo = icc_fragment(iccTopo, [lowTopo, upTopo]);
fprintf('ICC across two sessions, manual topography type:\n  %s (Np = %s participants with paired recordings)\n', ...
    FragICCTopo, n_string(size(TopoMatrix, 1)));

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


%%% REM vs other stages iota peak amplitude
StageStats = assemble_band_by_stage_stats(MetadataUnique, ScoringLabels, BandLabels, StatsResultsFolder, Parameters.Stats);

% --- iota R-vs-other-stages sentence fragments (main text Fig 4C paragraph)
fprintf('\nREM vs non-REM iota peak amplitude (FDR-corrected over Suppl Table 3):\n');
PA = StageStats.PeakAmplitude;
IotaIdx = find(strcmp(PA.Bands, 'Iota'));
BetaIdx = find(strcmp(PA.Bands, 'Beta'));
for StageIdx = 1:numel(PA.Stages)
    Frag = stat_fragment(struct('StatID', 't_paired', 't', PA.Tvals(IotaIdx, StageIdx), ...
        'p', PA.Padj(IotaIdx, StageIdx), 'd', PA.Dvals(IotaIdx, StageIdx), ...
        'N', PA.Nvals(IotaIdx, StageIdx)));
    fprintf('  R vs %s: %s\n', PA.Stages{StageIdx}, Frag);
end
fprintf('Beta same comparison (for the "W vs R: t = -25.56" sentence):\n');
WStageIdx = find(strcmp(PA.Stages, 'W'));
fprintf('  R vs W (beta peak amplitude): %s\n', stat_fragment(struct('StatID', 't_paired', ...
    't', PA.Tvals(BetaIdx, WStageIdx), 'p', PA.Padj(BetaIdx, WStageIdx), ...
    'd', PA.Dvals(BetaIdx, WStageIdx), 'N', PA.Nvals(BetaIdx, WStageIdx))));


%% topography correlations

load(fullfile(CacheDir, 'Topographies.mat'), 'CustomTopographies')

IotaTopographies = squeeze(CustomTopographies(:, :, 5, 5));
IotaNight1 =  squeeze(CustomTopographies(MetadataNight1.RecordingIndex, :, 5, 5));
IotaNight2 =  squeeze(CustomTopographies(MetadataNight2.RecordingIndex, :, 5, 5));

%%% Within- vs between-subject iota topography similarity across the two
%%% recording nights, tested with a permutation test. This adapts the
%%% twin-pair topography analysis in scripts_Twins/Stats_Twins.m, using one
%%% person's two nights in place of a twin pair.
%%%
%%% Setup. For every ordered pair of subjects we take the spatial
%%% (across-channel) Pearson correlation between subject i's night-1 iota
%%% topography and subject j's night-2 topography, giving an N x N matrix.
%%% Its diagonal is the matched, within-subject similarity (same person, two
%%% nights); the off-diagonal entries are between-subject similarities
%%% (one person's night against a different person's night). Correlations are
%%% Fisher z-transformed (atanh) before averaging because r is bounded and
%%% non-normal; means are transformed back to r (tanh) for reporting.
%%%
%%% Test. The statistic is the mean within-subject correlation (the diagonal,
%%% in Fisher-z space). Under the null hypothesis a person's two nights are no
%%% more alike than two different people's nights, so night-2 identity is
%%% exchangeable across subjects. We build the null distribution by randomly
%%% permuting the night-2 subject labels nPerm times and, for each
%%% permutation, taking the mean correlation along the permuted (shuffled)
%%% pairing. The one-sided permutation p-value is the proportion of permuted
%%% means at least as large as the observed within-subject mean, using the
%%% standard (count + 1) / (nPerm + 1) estimator. Each permutation is a
%%% derangement (no subject matched to itself), so the null is purely
%%% between-subject, as is standard in identifiability analyses. We also report a permutation
%%% z-score, z = (observed - mean(null)) / std(null): how many null standard
%%% deviations the observed within-subject similarity sits above chance. The
%%% RNG is seeded so the permutation result is reproducible.

nSubjects = size(IotaNight1, 1);
TopoZ = nan(nSubjects);   % Fisher z-transformed across-channel correlations
for ii = 1:nSubjects
    for jj = 1:nSubjects
        TopoZ(ii, jj) = atanh(corr(IotaNight1(ii, :)', IotaNight2(jj, :)', 'Rows', 'complete'));
    end
end

OnDiag = logical(eye(nSubjects));
WithinZ  = TopoZ(OnDiag);    % same person, night 1 vs night 2 (matched)
BetweenZ = TopoZ(~OnDiag);   % different people, night 1 vs night 2 (randomised)
WithinZ  = WithinZ(isfinite(WithinZ));
BetweenZ = BetweenZ(isfinite(BetweenZ));

ObservedZ = mean(WithinZ);   % test statistic, Fisher-z space

rng(0, 'twister');           % seed so the permutation result is reproducible
nPerm = 10000;
NullMeans = nan(nPerm, 1);
for PermIdx = 1:nPerm
    % derangement: match each night-1 topography to a different person's
    % night-2 (reject any shuffle leaving someone matched to themselves)
    Perm = randperm(nSubjects);
    while any(Perm == 1:nSubjects)
        Perm = randperm(nSubjects);
    end
    PermZ = TopoZ(sub2ind([nSubjects, nSubjects], (1:nSubjects)', Perm'));
    NullMeans(PermIdx) = mean(PermZ(isfinite(PermZ)));
end

pPerm = (sum(NullMeans >= ObservedZ) + 1) / (nPerm + 1);
zPerm = (ObservedZ - mean(NullMeans)) / std(NullMeans);
PermStats = struct('StatID', 'z_perm', 'z', zPerm, 'p', pPerm);

section_header('Topography correlations: within- vs between-subject (two nights, permutation test)')
fprintf('  Within-subject (same person, two nights) iota topography correlation: R = %s (Np = %s).\n', ...
    r_string(tanh(ObservedZ)), n_string(numel(WithinZ)));
fprintf('  Between-subject (randomised pairs) iota topography correlation: R = %s (recording pairs = %s).\n', ...
    r_string(tanh(mean(BetweenZ))), n_string(numel(BetweenZ)));
fprintf('  Within > between (one-sided, %s permutations): %s\n', ...
    n_string(nPerm), stat_fragment(PermStats));


%% Basic Age effects

AmplitudeThreshold = Parameters.AmplitudeThreshold;

BWMask = ~isnan(MetadataUnique.R_PeakBandwidth_Iota) & ...
    MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;
BWBins = [0 20 40 80];
BWBinIdx = discretize(MetadataUnique.Age, BWBins);

fprintf('\nProportion narrowband (BW < %.1f Hz) by age bin, peaks >= %.1f pp:\n', ...
    SplitBandwidthValue, AmplitudeThreshold);
nBins = numel(BWBins) - 1;
NarrowCounts = zeros(nBins, 1); TotalCounts = zeros(nBins, 1);
for BinIdx = 1:nBins
    InBin = BWBinIdx == BinIdx & BWMask;
    TotalCounts(BinIdx) = nnz(InBin);
    NarrowCounts(BinIdx) = nnz(InBin & MetadataUnique.R_PeakBandwidth_Iota < SplitBandwidthValue);
    fprintf('  %.0f-%.0f y.o.: narrow = %s / %s (%s)\n', BWBins(BinIdx), BWBins(BinIdx+1), ...
        n_string(NarrowCounts(BinIdx)), n_string(TotalCounts(BinIdx)), ...
        pct_string(NarrowCounts(BinIdx)/max(TotalCounts(BinIdx),1)));
end

% Unpaired t-test: iota bandwidth in children vs older adults
% (above-threshold peaks only, same BWMask as the proportions above).
KidsMask  = MetadataUnique.Age <  20 & BWMask;
OlderMask = MetadataUnique.Age >= 40 & BWMask;
SBW = unpaired_ttest(MetadataUnique.R_PeakBandwidth_Iota(KidsMask), ...
    MetadataUnique.R_PeakBandwidth_Iota(OlderMask), Stats);
fprintf('\nIota bandwidth, children (<20 y) vs older adults (>=40 y):\n');
fprintf('  children %s Hz (Np = %s) vs older adults %s Hz (Np = %s); %s\n', ...
    mean_sd_string(SBW.mean1, SBW.std1), n_string(SBW.N(2)), ...
    mean_sd_string(SBW.mean2, SBW.std2), n_string(SBW.N(1)), ...
    stat_fragment(SBW));

%%
disp(' ')

disp('_________Custom power by REM duration for iota and beta _________')

RemDur  = AllCycleDataAboveThreshold.REMDur;
IotaPow = AllCycleDataAboveThreshold.CustomPower_Iota;
BetaPow = AllCycleDataAboveThreshold.CustomPower_Beta;

% (i) per-panel pairwise (matches Fig 4F)
ValidIota = isfinite(RemDur) & isfinite(IotaPow);
ValidBeta = isfinite(RemDur) & isfinite(BetaPow);
[rIotaFig, pIotaFig] = corr(RemDur(ValidIota), IotaPow(ValidIota));
[rBetaFig, pBetaFig] = corr(RemDur(ValidBeta), BetaPow(ValidBeta));
nIotaFig = nnz(ValidIota);
nBetaFig = nnz(ValidBeta);

% (ii) common subset for Steiger's z
Both = isfinite(RemDur) & isfinite(IotaPow) & isfinite(BetaPow);
[rIotaC, pIotaC] = corr(RemDur(Both), IotaPow(Both));
[rBetaC, pBetaC] = corr(RemDur(Both), BetaPow(Both));
[rIB,    pIB]    = corr(IotaPow(Both), BetaPow(Both));
nCommon = nnz(Both);

SteigerOut = compare_corr_steiger(rIotaC, rBetaC, rIB, nCommon, 'both', 0.05, 'cycles');

disp(' ')

disp('____Custom power vs REM duration by age_____')

AgeGroupEdges  = {[-inf 20], [20 40], [40 inf]};
AgeGroupLabels = {'children (<=20 y)', 'adults (20-40 y)', 'older adults (>40 y)'};
for GroupIdx = 1:numel(AgeGroupEdges)
    Edges = AgeGroupEdges{GroupIdx};
    Keep = AllCycleDataAboveThreshold.Age > Edges(1) & AllCycleDataAboveThreshold.Age <= Edges(2);
    RemDurG  = AllCycleDataAboveThreshold.REMDur(Keep);
    IotaPowG = AllCycleDataAboveThreshold.CustomPower_Iota(Keep);
    ValidG = isfinite(RemDurG) & isfinite(IotaPowG);
    [r, p] = corr(RemDurG(ValidG), IotaPowG(ValidG));
    fprintf('  Iota power vs REM duration, %s: %s\n', ...
        AgeGroupLabels{GroupIdx}, corr_fragment(r, p, nnz(ValidG), 'cycles'));
end

%%
disp(' ')

disp('____Transitions_____')


SigMidpointCol = 3; % [Min Max x50 Speed RMSE CorrectDirection]
SigDirectionCol = 6;
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
PairAboveThreshold = ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Beta >= AmplitudeThreshold & ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

for TransitionLabel = {'IntoREM', 'OutofREM'}
    TLabel = TransitionLabel{1};
    SigArr = SigmoidData.(['Sigmoids', TLabel]);
    % Fits are participant averages. Report each band independently, including
    % opposite-direction fits; missing/rejected fits are outside the denominator.
    if size(SigArr, 3) >= SigDirectionCol
        for DirectionBand = {'Beta', 'Iota'}
            DirectionBandName = DirectionBand{1};
            DirectionBandIdx = find(strcmp(BandLabels, DirectionBandName), 1);
            CorrectDirection = SigArr(:, DirectionBandIdx, SigDirectionCol);
            NCorrect = nnz(CorrectDirection == 1);
            NIncorrect = nnz(CorrectDirection == 0);
            NClassified = NCorrect + NIncorrect;
            NMissing = nnz(isnan(CorrectDirection));
            if NClassified > 0
                fprintf('\nTransition direction (%s, %s): correct %d/%d (%.1f%%), incorrect %d/%d (%.1f%%) participants; no usable fit/data: %d.\n', ...
                    TLabel, DirectionBandName, NCorrect, NClassified, 100*NCorrect/NClassified, ...
                    NIncorrect, NClassified, 100*NIncorrect/NClassified, NMissing);
            else
                fprintf('\nTransition direction (%s, %s): no classified participants; no usable fit/data: %d.\n', ...
                    TLabel, DirectionBandName, NMissing);
            end
        end
    else
        fprintf('\nTransition direction (%s): unavailable in this cache; rerun Analysis6_Transitions to save CorrectDirection.\n', TLabel);
    end
    MidpointBeta = SigArr(:, BetaIdx, SigMidpointCol);
    MidpointIota = SigArr(:, IotaIdx, SigMidpointCol);
    ValidPair = PairAboveThreshold & isfinite(MidpointBeta) & isfinite(MidpointIota);
    ValidPair = isfinite(MidpointBeta) & isfinite(MidpointIota);
    S = paired_ttest(MidpointIota(ValidPair), MidpointBeta(ValidPair), Parameters.Stats);
    fprintf('\nSigmoid midpoint (%s): iota %s min, beta %s min; beta-minus-iota mean diff = %s min; %s\n', ...
        TLabel, mean_sd_string(S.mean1, S.std1), mean_sd_string(S.mean2, S.std2), ...
        num_string(S.mean_diff, 2), ...
        stat_fragment(S));
end


%%% Beta vs iota sigmoid midpoint difference shrinks with age (Fig 5G)
MidpointDiffInto = SigmoidData.SigmoidsIntoREM(:, IotaIdx, SigMidpointCol) - ...
    SigmoidData.SigmoidsIntoREM(:, BetaIdx, SigMidpointCol);
Valid = PairAboveThreshold & isfinite(MidpointDiffInto) & ...
    isfinite(SigmoidData.MetadataUnique.Age);
[rMidpointDiff, p] = corr(MidpointDiffInto(Valid), SigmoidData.MetadataUnique.Age(Valid));
fprintf('\nIota-minus-beta sigmoid midpoint diff (into REM) vs age:\n');
fprintf('  %s\n', corr_fragment(rMidpointDiff, p, nnz(Valid)));

%% Sex differences in peak amplitude
disp(' ')
disp('____Peak amplitude: male vs female (age-matched, unpaired)_____')

% Match males to females by age (sex ignored in the matcher, so the patient
% group is males and the control group the age-matched females).

AmpMeasures = { ...
    'R_PeakAmplitude_Iota',   'REM iota'; ...
    'N2_PeakAmplitude_Sigma', 'N2 sigma'; ...
    'W_PeakAmplitude_Alpha',  'wake alpha'};

for MeasureIdx = 1:size(AmpMeasures, 1)
    Col = AmpMeasures{MeasureIdx, 1};
    Label = AmpMeasures{MeasureIdx, 2};
    StageName = extractBefore(Col, '_');
    MaleData = MetadataUniqueMale.(Col)(~isnan(MetadataUniqueMale.([StageName, '_Power_Theta'])));
    FemaleData = MetadataUniqueFemale.(Col)(~isnan(MetadataUniqueFemale.([StageName, '_Power_Theta'])));
    SSex = unpaired_ttest(MaleData, FemaleData, Stats);
    fprintf('\n%s peak amplitude, male vs female:\n', Label);
    fprintf('  male %s pp (Np = %s) vs female %s pp (Np = %s); %s\n', ...
        mean_sd_string(SSex.mean1, SSex.std1), n_string(SSex.N(2)), ...
        mean_sd_string(SSex.mean2, SSex.std2), n_string(SSex.N(1)), ...
        stat_fragment(SSex));
end

diary off

% disp() of model objects embeds command-window markup (<strong>, hyperlinks)
% that plain-text readers show verbatim; strip it so the saved file is clean.
remove_console_markup(DiaryFile)


function StageStats = assemble_band_by_stage_stats(MetadataUnique, ScoringLabels, BandLabels, Destination, StatsParameters)

REMStageName = 'R';
NonREMStages = ScoringLabels(~strcmp(ScoringLabels, REMStageName));
StatsMetrics = {'PeriodicPower', 'Power', 'PeakAmplitude'};

StageStats = struct();

for MetricIdx = 1:numel(StatsMetrics)

    %%% run all stats for all pairwise comparisons
    Metric = StatsMetrics{MetricIdx};
    Pvals = nan(numel(BandLabels), numel(NonREMStages));
    Tvals = nan(numel(BandLabels), numel(NonREMStages));
    Dvals = nan(numel(BandLabels), numel(NonREMStages));
    Nvals = zeros(numel(BandLabels), numel(NonREMStages));

    for BandIdx = 1:numel(BandLabels)
        Band = BandLabels{BandIdx};
        REMData = MetadataUnique.([REMStageName, '_', Metric, '_', Band]);
        for StageIdx = 1:numel(NonREMStages)
            StageData = MetadataUnique.([NonREMStages{StageIdx}, '_', Metric, '_', Band]);
            EnoughData = ~isnan(MetadataUnique.([NonREMStages{StageIdx}, '_Power_Theta'])) & ...
                ~isnan(MetadataUnique.R_Power_Theta);
            S = paired_ttest(StageData(EnoughData), REMData(EnoughData), StatsParameters);
            if ~isfinite(S.t); continue; end
            Pvals(BandIdx, StageIdx) = S.p;
            Tvals(BandIdx, StageIdx) = S.t;
            Dvals(BandIdx, StageIdx) = S.d;
            Nvals(BandIdx, StageIdx) = S.N;
        end
    end

    % correct for multiple cmparisons
    [~, ~, ~, pFDR] = fdr_bh(Pvals(:), StatsParameters.Alpha, StatsParameters.ttest.dep);
    pFDR = reshape(pFDR, size(Pvals));

    StageStats.(Metric) = struct('Tvals', Tvals, 'Padj', pFDR, 'Dvals', Dvals, ...
        'Nvals', Nvals, 'Bands', {BandLabels}, 'Stages', {NonREMStages});

    % assemble into a table and save it
    StatsTable = table(BandLabels(:), 'VariableNames', {'Band'});
    for StageIdx = 1:numel(NonREMStages)
        Col = strings(numel(BandLabels), 1);
        for BandIdx = 1:numel(BandLabels)
            if isnan(Tvals(BandIdx, StageIdx))
                Col(BandIdx) = "NA";
            else
                Col(BandIdx) = stat_fragment(struct('StatID', 't_paired', ...
                    't', Tvals(BandIdx, StageIdx), 'p', pFDR(BandIdx, StageIdx), ...
                    'd', Dvals(BandIdx, StageIdx), 'N', Nvals(BandIdx, StageIdx)));
            end
        end
        StatsTable.(NonREMStages{StageIdx}) = Col;
    end

    CSVPath = fullfile(Destination, ['Figure4_StatsTable_REMvsNonREM_', Metric, '.csv']);
    writetable(StatsTable, CSVPath);
end
end

%% Topography

