% Here, all the stats about whose in the dataset get run.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;


StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

Metadata_OG = adjust_metadata(Metadata, false); % this just removes the datasets not included in this study, like Providence, and epilepsy

[Metadata, MetadataUnique] = adjust_metadata(Metadata, true, 'Sessions');


NINMetadataUnique = MetadataUnique(strcmp(MetadataUnique.Lab, 'NIN'), :);
[MetadataInsomnia, MetadataAdultControls] = match_participants(NINMetadataUnique, strcmp(NINMetadataUnique.Group, 'insomnia'), true, 1);

KISPIMetadataUnique = MetadataUnique(strcmp(MetadataUnique.Lab, 'KISPI'), :);
[MetadataADHD, MetadataKidsControls] = match_participants(KISPIMetadataUnique, strcmp(KISPIMetadataUnique.Group, 'ADHD'), true, 1);

%% sleep macrostruture comparison
 % JUst for myself, a lot of glorious nothing
RoundTo = 0; % decimal places for mean +- SD cells in the output table

clc
% Unpaired t-tests comparing patients and controls for the following variables

VariablesToCompare = {'Age', 'TST', 'SleepEfficiency', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', 'TimeN3', 'PercN3', 'TimeREM', 'PercREM', 'SOL', 'REMLat', 'WASO'};

StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);

SleepTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];


disp(SleepTable)
writetable(SleepTable, fullfile(StatsResultsFolder, 'SleepParameters_Table.csv'))


%%  peaks comparison

RoundTo = 2; % decimal places for mean +- SD cells in the output table


clc
% Unpaired t-tests comparing patients and controls for the following variables

VariablesToCompare = Metadata.Properties.VariableNames;
VariablesToCompare(~contains(VariablesToCompare, 'Peak')) = [];
VariablesToCompare(contains(VariablesToCompare, {'Channel', 'Prominance'})) = [];

StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);

EEGTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];


disp(EEGTable)
writetable(EEGTable, fullfile(StatsResultsFolder, 'PeaksParameters_Table.csv'))


%% periodic power

RoundTo = 2; % decimal places for mean +- SD cells in the output table


clc
% Unpaired t-tests comparing patients and controls for the following variables

VariablesToCompare = Metadata.Properties.VariableNames;
VariablesToCompare(~contains(VariablesToCompare, 'PeriodicPower')) = [];

StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);

EEGTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];


disp(EEGTable)
writetable(EEGTable, fullfile(StatsResultsFolder, 'PeriodicPowerParameters_Table.csv'))


%% Totals
clc

disp(['Out of an initial ', num2str(size(Metadata_OG, 1)), ' recordings, ',  ...
    num2str(size(Metadata, 1)), ' had at least ', num2str(Parameters.MinStageMinutes), ' min of clean REM sleep and were included in the analysis.' ...
    ' Recordings could be lost due to damaged/incomplete files, too many artefacts, or too little REM sleep.'])

disp(' ')

disp(['The final dataset included ', num2str(size(MetadataUnique, 1)), ' participants ', ...
    num2str(round(min(MetadataUnique.Age))) ' to ',  num2str(round(max(MetadataUnique.Age))) ...
    ' years old, ', num2str(nnz(strcmp(MetadataUnique.Sex, 'f'))), ' female.'])

disp(group_summary(MetadataUnique, 'ADHD', 'ADHD'))
disp(group_summary(MetadataUnique, 'insomnia', 'insomnia'))


function S = group_summary(MetadataUnique, GroupCode, GroupLabel)
InGroup = strcmp(MetadataUnique.Group, GroupCode);
Ages = MetadataUnique.Age(InGroup);
S = ['Of these, ', num2str(nnz(InGroup)), ' were diagnosed with ', GroupLabel, ' (', ...
    num2str(round(min(Ages))), '-', num2str(round(max(Ages))), ' years old, ', ...
    num2str(nnz(strcmp(MetadataUnique.Sex(InGroup), 'f'))), ' female).'];
end


function StatTable = stat_table(Table1, Table2, VariablesToCompare, Stats, GroupNames, RoundTo)
% Build a per-variable summary table. With Table2 empty, returns
% [Variable, GroupNames{1}]. With Table2 provided, returns
% [Variable, GroupNames{1}, GroupNames{2}, '<g1> v <g2>'] including a stat
% string (t, FDR-corrected p, Cohen's d, df). First row is N for each
% group. RoundTo sets the decimal places shown in the mean +- SD cells.

nVars = numel(VariablesToCompare);

if isempty(Table2)
    Rows = cell(nVars + 1, 2);
    Rows(1, :) = {'N', n_string(height(Table1))};
    for VarIdx = 1:nVars
        Var = VariablesToCompare{VarIdx};
        Values = Table1.(Var);
        Rows{VarIdx+1, 1} = Var;
        Rows{VarIdx+1, 2} = mean_sd_string(mean(Values, 'omitnan'), std(Values, 'omitnan'), RoundTo);
    end
    StatTable = cell2table(Rows, 'VariableNames', {'Variable', GroupNames{1}});
    return
end

% run the stat per variable, then FDR-correct the p column
StatResults = nan(nVars, 4); % [t, p, d, df]
for VarIdx = 1:nVars
    Var = VariablesToCompare{VarIdx};
    StatResults(VarIdx, :) = unpaired_continuous_comparison(Table1.(Var), Table2.(Var));
end
[~, ~, ~, P_FDR] = fdr_bh(StatResults(:, 2), Stats.Alpha, Stats.ttest.dep);
ExpectedDf = height(Table1) + height(Table2) - 2;

Rows = cell(nVars + 1, 4);
Rows(1, :) = {'N', n_string(height(Table1)), n_string(height(Table2)), ''};
for VarIdx = 1:nVars
    Var = VariablesToCompare{VarIdx};
    V1 = Table1.(Var);
    V2 = Table2.(Var);
    Df = StatResults(VarIdx, 4);
    DfToShow = NaN;
    if Df < ExpectedDf
        DfToShow = Df;
    end
    Rows{VarIdx+1, 1} = Var;
    Rows{VarIdx+1, 2} = mean_sd_string(mean(V1, 'omitnan'), std(V1, 'omitnan'), RoundTo);
    Rows{VarIdx+1, 3} = mean_sd_string(mean(V2, 'omitnan'), std(V2, 'omitnan'), RoundTo);
    Rows{VarIdx+1, 4} = assemble_string(StatResults(VarIdx, 1), P_FDR(VarIdx), StatResults(VarIdx, 3), DfToShow);
end

StatTable = cell2table(Rows, 'VariableNames', ...
    {'Variable', GroupNames{1}, GroupNames{2}, [GroupNames{1}, ' v ', GroupNames{2}]});
end



function StatResult = unpaired_continuous_comparison(Data1, Data2)
% Returns [t, p, d, df] from an unpaired t-test. Swap implementation here
% to switch the statistical test for all comparisons.

Data1 = Data1(~isnan(Data1));
Data2 = Data2(~isnan(Data2));

if numel(Data1) < 2 || numel(Data2) < 2
    StatResult = [NaN, NaN, NaN, NaN];
    return
end

[~, p, ~, TStats] = ttest2(Data1, Data2);
d = cohenD(Data1, Data2, false);
StatResult = [TStats.tstat, p, d, TStats.df];
end


function S = assemble_string(t, p, d, df)
% Compose a t-test fragment: "t = 2.34, p = .032, d = .18". df is only
% included if finite (caller passes NaN to omit it).

if ~isfinite(p)
    S = '';
    return
end
S = ttest_fragment(t, p, d, df);
end