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

StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, false, 'Sessions');

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')
AllCycleData = adjust_metadata(AllCycleData, false);
AllCycleDataAboveThreshold = AllCycleData;

for BandIdx = 1:numel(BandLabels)
     BandName = BandLabels{BandIdx};
    AllCycleDataAboveThreshold.(['CustomPower_' BandName])(AllCycleDataAboveThreshold.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold) = nan;
end

SigmoidData = load(fullfile(CacheDir, 'TransitionSigmoids.mat'), 'SigmoidsIntoREM', 'SigmoidsOutofREM'); % TODO select those above threshold?

%%%%%%%%%%%%%%%%%%%%
%%% Section 3.1 Iota as a marker of REM sleep
clc
section_header('3.1 Iota as a marker of REM sleep')


%% 
disp(' ')
disp('____basic peak properties_____')

%%% correlate wake and rem iota peak
WFreq = MetadataUnique.W_PeakFrequency_Iota;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
fprintf('Wake vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);

%%% ICC of all data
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

% CLAUDETODO: after all the text is displayed, save the command window text
% as a txt in the stats folder.


%%% REM vs other stages iota peak amplitude
StageStats = assemble_band_by_stage_stats(MetadataUnique, ScoringLabels, BandLabels, StatsResultsFolder, Parameters.Stats);

% --- iota R-vs-other-stages sentence fragments (main text Fig 4C paragraph)
fprintf('\nREM vs non-REM iota peak amplitude (FDR-corrected over Suppl Table 3):\n');
PA = StageStats.PeakAmplitude;
IotaIdx = find(strcmp(PA.Bands, 'Iota'));
BetaIdx = find(strcmp(PA.Bands, 'Beta'));
for StageIdx = 1:numel(PA.Stages)
    Frag = ttest_fragment(PA.Tvals(IotaIdx, StageIdx), PA.Padj(IotaIdx, StageIdx), ...
        PA.Dvals(IotaIdx, StageIdx), PA.Nvals(IotaIdx, StageIdx) - 1);
    fprintf('  R vs %s: %s\n', PA.Stages{StageIdx}, Frag);
end
fprintf('Beta same comparison (for the "W vs R: t = -25.56" sentence):\n');
WStageIdx = find(strcmp(PA.Stages, 'W'));
fprintf('  R vs W (beta peak amplitude): %s\n', ttest_fragment(PA.Tvals(BetaIdx, WStageIdx), ...
    PA.Padj(BetaIdx, WStageIdx), PA.Dvals(BetaIdx, WStageIdx), PA.Nvals(BetaIdx, WStageIdx) - 1));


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

% CLAUDETODO: do a unpaired ttest comparing kids and older adults
% bandwidth, and provide effect size 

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

SteigerOut = compare_corr_steiger(rIotaC, rBetaC, rIB, nCommon);

disp(' ')

disp('____Custom power vs REM duration by age_____')


Keep = AllCycleDataAboveThreshold.Age <=20;
[r, p ] = corr(AllCycleDataAboveThreshold.REMDur(Keep), AllCycleDataAboveThreshold.CustomPower_Iota(Keep), 'Rows','complete');
disp(['kid', num2str(r), ' ', num2str(p)])


Keep = AllCycleDataAboveThreshold.Age >20 & AllCycleDataAboveThreshold.Age <=40;
[r, p ] = corr(AllCycleDataAboveThreshold.REMDur(Keep), AllCycleDataAboveThreshold.CustomPower_Iota(Keep), 'Rows','complete');
disp([ 'mid', num2str(r), ' ', num2str(p)])


Keep = AllCycleDataAboveThreshold.Age >40;
[r, p ] = corr(AllCycleDataAboveThreshold.REMDur(Keep), AllCycleDataAboveThreshold.CustomPower_Iota(Keep), 'Rows','complete');
disp([ 'old' num2str(r), ' ', num2str(p)])

% CLAUDETODO use your function to display the r and p values, make the
% string nice, use better labels

%%
disp(' ')

disp('____Transitions_____')


SigOnsetCol = 3; % parameterize_transitions returns [Min Max Onset Speed RMSE]
BetaIdx = 4;
IotaIdx = 5;

for TransitionLabel = {'IntoREM', 'OutofREM'}
    TLabel = TransitionLabel{1};
    SigArr = SigmoidData.(['Sigmoids', TLabel]);
    OnsetBeta = SigArr(:, BetaIdx, SigOnsetCol);
    OnsetIota = SigArr(:, IotaIdx, SigOnsetCol);
    S = paired_ttest(OnsetIota, OnsetBeta, Parameters.Stats);
    fprintf('\nSigmoid midpoint, beta minus iota (%s): mean diff = %s min; %s\n', ...
        TLabel, t_string(S.mean_diff, 2), ...
        ttest_fragment(S.t, S.p, S.(Parameters.Stats.Paired.ES), S.df)); %CLAUDETODO print also the mean and standard devition of beta and iota midpoints
end


%%% Beta vs iota sigmoid onset time difference shrinks with age (Fig 5G)
OnsetDiffInto = SigmoidData.SigmoidsIntoREM(:, 5, 3) - SigmoidData.SigmoidsIntoREM(:, 4, 3);
Valid = isfinite(OnsetDiffInto) & isfinite(UniqueMetadata.Age);
[rOnsetDiff, p] = corr(OnsetDiffInto(Valid), UniqueMetadata.Age(Valid));
fprintf('\nIota-minus-beta sigmoid onset diff (into REM) vs age:\n');
fprintf('  %s\n', corr_fragment(rOnsetDiff, p, nnz(Valid)));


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
            S = paired_ttest(StageData, REMData, StatsParameters);
            if ~isfinite(S.t); continue; end
            Pvals(BandIdx, StageIdx) = S.p;
            Tvals(BandIdx, StageIdx) = S.t;
            Dvals(BandIdx, StageIdx) = S.(StatsParameters.Paired.ES);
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
                Col(BandIdx) = sprintf('t = %.2f; p = %.3g; d = %.2f; N = %d', ...
                    Tvals(BandIdx, StageIdx), pFDR(BandIdx, StageIdx), Dvals(BandIdx, StageIdx), Nvals(BandIdx, StageIdx));
            end
        end
        StatsTable.(NonREMStages{StageIdx}) = Col;
    end

    CSVPath = fullfile(Destination, ['Figure4_StatsTable_REMvsNonREM_', Metric, '.csv']);
    writetable(StatsTable, CSVPath);
end
end

%% Topography

