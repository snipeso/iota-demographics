% Compares REM with wake, N1, N2 and N3 across frequency bands using
% AllStagePeaksByBand.mat. Saves paired tests for log power, periodic power
% and peak amplitude as Supplementary Tables 1–3 in Results/Stats.
% Uses Transitions.mat for the paired beta and iota transition tests.
% Saves the statistics and report in Results/Stats.

%% Parameters and shared metadata

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
AmplitudeThreshold = Parameters.AmplitudeThreshold;
StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Iota specificity to REM sleep';

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[~, MetadataUnique] = adjust_metadata(Metadata);


%% Iota specificity to REM sleep

section_header(Heading)

SigmoidData = load(fullfile(CacheDir, 'Transitions.mat'), 'SigmoidsIntoREM', 'SigmoidsOutofREM', 'MetadataUnique');


% Paired peak-amplitude tests for the manuscript and Supplementary Tables 1–3.
StageStats = assemble_band_by_stage_stats(MetadataUnique, ScoringLabels, BandLabels, StatsResultsFolder, Parameters.Stats);
ResultsText = stage_comparison_text(Heading, StageStats.PeakAmplitude);


TransitionHeading = sprintf('Paired beta and iota transition midpoints (both REM peak amplitudes >= %s pp)', ...
    num_string(AmplitudeThreshold, 1));
section_header(TransitionHeading)

SigMidpointCol = 3; % [Min Max x50 Speed RMSE CorrectDirection]
BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);

for TransitionLabel = {'IntoREM', 'OutofREM'}
    TLabel = TransitionLabel{1};
    SigArr = SigmoidData.(['Sigmoids', TLabel]);
    MidpointBeta = SigArr(:, BetaIdx, SigMidpointCol);
    MidpointIota = SigArr(:, IotaIdx, SigMidpointCol);
    ValidPair = isfinite(MidpointBeta) & isfinite(MidpointIota) & ...
        SigmoidData.MetadataUnique.R_PeakAmplitude_Beta >= AmplitudeThreshold & ...
        SigmoidData.MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;
    S = paired_ttest(MidpointIota(ValidPair), MidpointBeta(ValidPair), Parameters.Stats);
    ResultsText(end+1, :) = {Heading, TransitionHeading, transition_text(TLabel, S)};
end


ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results3_REMSpecificity.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results3_REMSpecificity_results.mat'), ...
    'ResultsText', 'Parameters', 'StageStats');

function StageStats = assemble_band_by_stage_stats(MetadataUnique, ScoringLabels, BandLabels, Destination, StatsParameters)

REMStageName = 'R';
NonREMStages = ScoringLabels(~strcmp(ScoringLabels, REMStageName));
StatsMetrics = {'Power', 'PeriodicPower', 'PeakAmplitude'}; % Suppl. Tables 1–3

StageStats = struct();

for MetricIdx = 1:numel(StatsMetrics)

    % Run all stats for the pairwise comparisons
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

    writetable(StatsTable, fullfile(Destination, sprintf('SupplTable%d_%s.csv', MetricIdx, Metric)));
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
            Frag = stat_fragment(PrintedStat);
        else
            Frag = stat_fragment(PrintedStat, 'df', PrintedStat.N-1);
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
Rows = [{Heading, 'Iota peak amplitudes across sleep stages', ['(', strjoin(IotaParts, [';', newline]), ')']}; Rows];
end

function Text = transition_text(TLabel, S)
% The fitted midpoint difference is in minutes. Convert only the reported duration.
if strcmp(TLabel, 'IntoREM')
    Label = 'Beta activity anticipates the rise of iota by';
else
    Label = 'Beta activity decreases after iota by';
end
Text = sprintf('%s %s %s %s s\n(%s)', Label, num_string(60*abs(S.mean_diff), 0), ...
    char(177), num_string(60*S.std_diff, 0), stat_fragment(S));
end
