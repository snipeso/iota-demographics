% Iota specificity to REM sleep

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
Heading = 'Iota specificity to REM sleep';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')
AllCycleData = adjust_cycle_data(AllCycleData, Metadata);
AllCycleDataAboveThreshold = AllCycleData;

for BandIdx = 1:numel(BandLabels)
     BandName = BandLabels{BandIdx};
    AllCycleDataAboveThreshold.(['CustomPower_' BandName])(AllCycleDataAboveThreshold.(['R_PeakAmplitude_', BandName]) < AmplitudeThreshold) = nan;
end

SigmoidData = load(fullfile(CacheDir, 'Transitions.mat'), 'SigmoidsIntoREM', 'SigmoidsOutofREM', 'MetadataUnique');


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
fprintf('Beta peak amplitude: REM versus wake:\n');
WStageIdx = find(strcmp(PA.Stages, 'W'));
fprintf('  R vs W (beta peak amplitude): %s\n', stat_fragment(struct('StatID', 't_paired', ...
    't', PA.Tvals(BetaIdx, WStageIdx), 'p', PA.Padj(BetaIdx, WStageIdx), ...
    'd', PA.Dvals(BetaIdx, WStageIdx), 'N', PA.Nvals(BetaIdx, WStageIdx))));


% Text for the paper
ResultsText = [ResultsText; stage_comparison_text(Heading, PA)];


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

% Text for the paper
ResultsText(end+1, :) = {Heading, 'Periodic power and REM duration', sprintf('Iota periodic power and REM duration: %s; beta periodic power and REM duration: %s. These pooled correlations do not account for repeated measures.', ...
    corr_fragment(rIotaFig, pIotaFig, nIotaFig, 'cycles'), corr_fragment(rBetaFig, pBetaFig, nBetaFig, 'cycles'))};


disp(' ')

disp('____Transitions_____')


SigMidpointCol = 3; % [Min Max x50 Speed RMSE CorrectDirection]
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
PairAboveThreshold = ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Beta >= AmplitudeThreshold & ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

for TransitionLabel = {'IntoREM', 'OutofREM'}
    TLabel = TransitionLabel{1};
    SigArr = SigmoidData.(['Sigmoids', TLabel]);
    MidpointBeta = SigArr(:, BetaIdx, SigMidpointCol);
    MidpointIota = SigArr(:, IotaIdx, SigMidpointCol);
    ValidPair = PairAboveThreshold & isfinite(MidpointBeta) & isfinite(MidpointIota);
    ValidPair = isfinite(MidpointBeta) & isfinite(MidpointIota);
    S = paired_ttest(MidpointIota(ValidPair), MidpointBeta(ValidPair), Parameters.Stats);
    fprintf('\nSigmoid midpoint (%s): iota %s min, beta %s min; beta-minus-iota mean diff = %s min; %s\n', ...
        TLabel, mean_sd_string(S.mean1, S.std1), mean_sd_string(S.mean2, S.std2), ...
        num_string(S.mean_diff, 2), ...
        stat_fragment(S));

    % Text for the paper
    ResultsText(end+1, :) = {Heading, 'Paired beta and iota transition midpoints', ...
        transition_text(TLabel, S)};
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results3_REMSpecificity_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results3_REMSpecificity_results.mat'), ...
    'ResultsText', 'Parameters', 'StageStats');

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

function Rows = stage_comparison_text(Heading, PA)
Rows = {};
IotaParts = {};
for BandName = {'Iota', 'Beta', 'Theta'}
    BandIdx = find(strcmp(PA.Bands, BandName{1}));
    if strcmp(BandName{1}, 'Iota'); StagesToPrint = {'W', 'N1', 'N2', 'N3'};
    elseif strcmp(BandName{1}, 'Beta'); StagesToPrint = {'W'};
    else; StagesToPrint = {'N3'}; end
    for StageName = StagesToPrint
        StageIdx = find(strcmp(PA.Stages, StageName{1}));
        PrintedStat = struct('StatID', 't_paired', 't', PA.Tvals(BandIdx, StageIdx), ...
            'p', PA.Padj(BandIdx, StageIdx), 'd', PA.Dvals(BandIdx, StageIdx), 'N', PA.Nvals(BandIdx, StageIdx));
        if strcmp(BandName{1}, 'Theta')
            Frag = stat_fragment(PrintedStat, 'StatLabel', 't', 'NLabel', 'N');
        else
            Frag = stat_fragment(PrintedStat, 'StatLabel', 't', 'NLabel', '', 'df', PrintedStat.N-1);
        end
        if strcmp(BandName{1}, 'Iota')
            Label = ['R vs ', StageName{1}];
            if strcmp(StageName{1}, 'W'); Label = [Label, ' peak amplitudes']; end
            IotaParts{end+1} = [Label, ': ', Frag];
        else
            Rows(end+1, :) = {Heading, [BandName{1}, ' peak amplitude'], ...
                ['(R vs ', StageName{1}, ': ', Frag, ')']};
        end
    end
end
Rows = [{Heading, 'Iota peak amplitudes across sleep stages', ['(', strjoin(IotaParts, '; '), ')']}; Rows];
end

function Text = transition_text(TLabel, S)
% Preserve the fitted test and its sign; report the interval as a duration.
if strcmp(TLabel, 'IntoREM')
    Label = 'Beta activity anticipates the rise of iota by';
else
    Label = 'Beta activity decreases after iota by';
end
Text = sprintf('%s %s min (%s)', Label, num_string(abs(S.mean_diff)), ...
    stat_fragment(S, 'StatLabel', 't', 'NLabel', 'N'));
end
