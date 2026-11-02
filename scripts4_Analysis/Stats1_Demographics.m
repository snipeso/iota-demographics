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



% Map internal dataset names to public (anonymized) names. Datasets shared
% with the children-wake repo reuse its year-based codes (see
% children-wake/Analysis/PolishData.m), switched here to a 'Zurich <year>'
% style. Datasets not used in that study keep their original name as a
% placeholder so they're visible in the table until a code is assigned.
DatasetNames = struct();
DatasetNames.SleepLearning = 'Zurich 2008';
DatasetNames.ADHD          = 'Zurich 2010';
DatasetNames.BMSAdults     = 'Zurich 2016';
DatasetNames.BMS           = 'Zurich 2017';
DatasetNames.BMSSL         = 'Zurich 2019';
% not used in children-wake -- placeholders (original names) to recode later
DatasetNames.BMSSLmemo     = 'BMSSLmemo';
DatasetNames.EPISL         = 'EPISL';
DatasetNames.EmoReact      = 'EmoReact';
DatasetNames.Rebound       = 'Rebound';
DatasetNames.Synhom        = 'Synhom';
DatasetNames.ercp          = 'ercp';
DatasetNames.ssmd          = 'ssmd';
DatasetNames.vici          = 'vici';
DatasetNames.wrap          = 'wrap';

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'Metadata.mat'), 'Metadata', 'MetadataFull')

Metadata = adjust_metadata(Metadata, false); 

[Metadata, MetadataUnique] = adjust_metadata(Metadata, true, 'Sessions');

[MatchedInsomnia, MatchedAdultControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Group, 'insomnia'), true, 1);
[ MatchedADHD, MatchedKidsControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Group, 'ADHD'), true, 1);
AllADHD = MetadataUnique(strcmp(MetadataUnique.Group, 'ADHD'), :);
AllInsomnia = MetadataUnique(strcmp(MetadataUnique.Group, 'insomnia'), :);


%%% Sample sizes, age ranges, and handedness
section_header('Dataset composition')

fprintf('Recordings (Metadata):         Nr = %s\n', n_string(height(Metadata)));
fprintf('Participants (MetadataUnique): Np = %s, age %s-%s years (mean %s)\n', ...
    n_string(height(MetadataUnique)), n_string(min(MetadataUnique.Age)), ...
    n_string(max(MetadataUnique.Age)), num_string(mean(MetadataUnique.Age, 'omitnan'), 1));

% patient groups
GroupSpecs = {{'ADHD', 'ADHD'}, {'insomnia', 'insomnia'}};
for SpecIdx = 1:numel(GroupSpecs)
    Code = GroupSpecs{SpecIdx}{1};
    Label = GroupSpecs{SpecIdx}{2};
    InGroup = strcmp(MetadataUnique.Group, Code);
    Ages = MetadataUnique.Age(InGroup);
    fprintf('  %s: Np = %s, age %s-%s years\n', Label, n_string(nnz(InGroup)), ...
        n_string(min(Ages)), n_string(max(Ages)));
end

% handedness (participant-level): left, right, undetermined/unavailable
Handedness = MetadataUnique.Handedness;
nTotal  = numel(Handedness);
isLeft  = strcmp(Handedness, 'l');
isRight = strcmp(Handedness, 'r');
isOther = ~isLeft & ~isRight;
fprintf('Handedness: left %s (%s), right %s (%s), undetermined/unavailable %s (%s)\n', ...
    n_string(nnz(isLeft)),  pct_string(nnz(isLeft)/nTotal), ...
    n_string(nnz(isRight)), pct_string(nnz(isRight)/nTotal), ...
    n_string(nnz(isOther)), pct_string(nnz(isOther)/nTotal));


%% sleep macrostruture comparison
 % JUst for myself, a lot of glorious nothing
RoundTo = 0; % decimal places for mean +- SD cells in the output table

clc
% Unpaired t-tests comparing patients and controls for the following variables

VariablesToCompare = {'Age', 'TST', 'SleepEfficiency', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', 'TimeN3', 'PercN3', 'TimeREM', 'PercREM', 'SOL', 'REMLat', 'WASO'};

StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
StatTableADHD = stat_table(MatchedADHD, MatchedKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
StatTableInsomnia = stat_table(MatchedInsomnia, MatchedAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);

SleepTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];


disp(SleepTable)
writetable(SleepTable, fullfile(StatsResultsFolder, 'SleepParameters_Table.csv'))
% 
% 
% %%  peaks comparison
% 
% RoundTo = 2; % decimal places for mean +- SD cells in the output table
% 
% 
% clc
% % Unpaired t-tests comparing patients and controls for the following variables
% 
% VariablesToCompare = Metadata.Properties.VariableNames;
% VariablesToCompare(~contains(VariablesToCompare, 'Peak')) = [];
% VariablesToCompare(contains(VariablesToCompare, {'Channel', 'Prominance'})) = [];
% 
% StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
% StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
% StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);
% 
% EEGTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];
% 
% 
% disp(EEGTable)
% writetable(EEGTable, fullfile(StatsResultsFolder, 'PeaksParameters_Table.csv'))
% 
% 
% %% periodic power
% 
% RoundTo = 2; % decimal places for mean +- SD cells in the output table
% 
% 
% clc
% % Unpaired t-tests comparing patients and controls for the following variables
% 
% VariablesToCompare = Metadata.Properties.VariableNames;
% VariablesToCompare(~contains(VariablesToCompare, 'PeriodicPower')) = [];
% 
% StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare, Stats, {'All'}, RoundTo);
% StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo);
% StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo);
% 
% EEGTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];
% 
% 
% disp(EEGTable)
% writetable(EEGTable, fullfile(StatsResultsFolder, 'PeriodicPowerParameters_Table.csv'))
% 
% 
% %% has iota peak
% 
% load(fullfile(CacheDir, 'AverageStagePeaks.mat'),  'MatchHarmonics')
% [~, UniqueMatched] = adjust_metadata(MatchHarmonics, true);
% [MatchHarmonicsInsomnia, MatchHarmonicsAdultControls, MatchHarmonicsADHD, MatchHarmonicsKidsControls] = matched_groups(UniqueMatched);
% 
% RoundTo = 0;
% VariablesToCompare = MatchHarmonics.Properties.VariableNames;
% VariablesToCompare(~contains(VariablesToCompare, 'Frequency_Iota')) = [];
% 
% StatTableAll = stat_table(MatchHarmonics, [], VariablesToCompare, Stats, {'All'}, RoundTo, true);
% StatTableADHD = stat_table(MatchHarmonicsADHD, MatchHarmonicsKidsControls, VariablesToCompare, Stats, {'ADHD', 'ADHD Controls'}, RoundTo, true);
% StatTableInsomnia = stat_table(MatchHarmonicsInsomnia, MatchHarmonicsAdultControls, VariablesToCompare, Stats, {'Insomnia', 'Insomnia Controls'}, RoundTo, true);
% 
% IotaPeakTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];
% 
% 
% disp(IotaPeakTable)
% writetable(IotaPeakTable, fullfile(StatsResultsFolder, 'PeriodicPowerParameters_Table.csv'))
% 
% 
% 
%% Totals
clc

disp(['Out of an initial ', num2str(size(MetadataFull, 1)), ' recordings, ',  ...
    num2str(size(Metadata, 1)), ' had at least ', num2str(Parameters.MinStageMinutes), ' min of clean REM sleep and were included in the analysis.' ...
    ' Recordings could be lost due to damaged/incomplete files, too many artefacts, or too little REM sleep.'])

disp(' ')

disp(['The final dataset included ', num2str(size(MetadataUnique, 1)), ' participants ', ...
    num2str(round(min(MetadataUnique.Age))) ' to ',  num2str(round(max(MetadataUnique.Age))) ...
    ' years old, ', num2str(nnz(strcmp(MetadataUnique.Sex, 'f'))), ' female.'])

disp(group_summary(MetadataUnique, 'ADHD', 'ADHD'))
disp(group_summary(MetadataUnique, 'insomnia', 'insomnia'))


%% Per-dataset overview table
% One row per dataset (Dataset column), participant-level (MetadataUnique).

 ParticipantUnique = extractBefore(strcat(MetadataFull.ParticipantUnique, '_', MetadataFull.Participant), '_');
numel(unique(ParticipantUnique(strcmp(MetadataFull.Lab, 'NIN'))))
numel(unique(ParticipantUnique(strcmp(MetadataFull.Lab, 'KISPI'))))


%CLAUDETODO: print the raw numbers of participants

Datasets = unique(MetadataUnique.Dataset, 'stable');
nDatasets = numel(Datasets);

Rows = cell(nDatasets, 7);
for DatasetIdx = 1:nDatasets
    InDataset = strcmp(MetadataUnique.Dataset, Datasets{DatasetIdx});
    Sub = MetadataUnique(InDataset, :);

    PublicName = DatasetNames.(Datasets{DatasetIdx});
    N = height(Sub);
    MeanNights = sprintf('%.1f', nnz(strcmp(Metadata.Dataset, Datasets{DatasetIdx}))/N);
    % Round age bounds outward to enclose the observed range.
    AgeRange = sprintf('%g-%g', floor(min(Sub.Age)), ceil(max(Sub.Age)));
    GroupLabel = dataset_group_label(Sub.Group);
    PctFemale = sprintf('%.0f', 100*nnz(strcmp(Sub.Sex, 'f'))/N);

    Rows(DatasetIdx, :) = {PublicName, N, MeanNights, AgeRange, GroupLabel, PctFemale, ''};
end

DatasetTable = cell2table(Rows, 'VariableNames', ...
    {'Dataset', 'Np', 'MeanNights', 'AgeRange', 'Group', 'PercFemale', 'Reference'});

% sort by dataset name for a readable layout
DatasetTable = sortrows(DatasetTable, 'Dataset');

% append a Total row summarizing across all datasets
N = height(MetadataUnique);
MeanNights = sprintf('%.1f', height(Metadata)/N);
AgeRange = sprintf('%g-%g', floor(min(MetadataUnique.Age)), ceil(max(MetadataUnique.Age)));
PctFemale = sprintf('%.0f', 100*nnz(strcmp(MetadataUnique.Sex, 'f'))/N);
GroupBreakdown = sprintf('%.0f%% controls, %.0f%% adhd, %.0f%% insomnia', ...
    100*nnz(strcmp(MetadataUnique.Group, 'HC'))/N, ...
    100*nnz(strcmp(MetadataUnique.Group, 'ADHD'))/N, ...
    100*nnz(strcmp(MetadataUnique.Group, 'insomnia'))/N);
DatasetTable = [DatasetTable; {'Total', N, MeanNights, AgeRange, GroupBreakdown, PctFemale, ''}];

disp(DatasetTable)
writetable(DatasetTable, fullfile(StatsResultsFolder, 'DatasetOverview_Table.csv'))

%
function S = group_summary(MetadataUnique, GroupCode, GroupLabel)
InGroup = strcmp(MetadataUnique.Group, GroupCode);
Ages = MetadataUnique.Age(InGroup);
S = ['Of these, ', num2str(nnz(InGroup)), ' were diagnosed with ', GroupLabel, ' (', ...
    num2str(round(min(Ages))), '-', num2str(round(max(Ages))), ' years old, ', ...
    num2str(nnz(strcmp(MetadataUnique.Sex(InGroup), 'f'))), ' female).'];
end


function Label = dataset_group_label(Groups)
% Describe the group composition of a dataset. Pure controls/patients give
% a single word ('controls', 'adhd', 'insomnia'); a mix of controls and one
% patient type gives 'controls/<patients> (X% patients)'.

Display = containers.Map({'HC', 'ADHD', 'insomnia'}, {'controls', 'adhd', 'insomnia'});

Present = unique(Groups, 'stable');
IsPatient = ~strcmp(Present, 'HC');

if ~any(IsPatient) || all(IsPatient)
    % all controls, or all (one or more) patient types: list them
    Names = cellfun(@(g) Display(g), Present, 'UniformOutput', false);
    Label = strjoin(Names, '/');
    return
end

% controls plus patient type(s)
PatientNames = cellfun(@(g) Display(g), Present(IsPatient), 'UniformOutput', false);
PctPatients = 100*nnz(~strcmp(Groups, 'HC'))/numel(Groups);
Label = sprintf('controls/%s (%.0f%% patients)', strjoin(PatientNames, '/'), PctPatients);
end
%
% 
% function [Insomnia, AdultControls, ADHD, KidsControls] = matched_groups(Metadata)
% % Split a subject-level metadata table into the four age/sex-matched
% % groups used throughout the script: NIN insomnia vs adult controls,
% % KISPI ADHD vs kids controls.
% 
% NIN = Metadata(strcmp(Metadata.Lab, 'NIN'), :);
% [Insomnia, AdultControls] = match_participants(NIN, strcmp(NIN.Group, 'insomnia'), true, 1);
% 
% KISPI = Metadata(strcmp(Metadata.Lab, 'KISPI'), :);
% [ADHD, KidsControls] = match_participants(KISPI, strcmp(KISPI.Group, 'ADHD'), true, 1);
% end
% 
% 
function StatTable = stat_table(Table1, Table2, VariablesToCompare, Stats, GroupNames, RoundTo, CheckIfNan)
% Build a per-variable summary table. With Table2 empty, returns
% [Variable, GroupNames{1}]. With Table2 provided, returns
% [Variable, GroupNames{1}, GroupNames{2}, '<g1> v <g2>'] including a stat
% string. First row is N for each group. RoundTo sets the decimal places
% shown in the mean +- SD cells.
%
% CheckIfNan (default false): if true, treat each variable as a binary
% presence flag (1 = value provided, 0 = NaN). Group cells become
% "N (pct%)" of non-NaN; comparison is a chi-squared test with the odds
% ratio reported in place of Cohen's d.

arguments
    Table1 table
    Table2
    VariablesToCompare cell
    Stats struct
    GroupNames cell
    RoundTo (1,1) double
    CheckIfNan (1,1) logical = false
end

nVars = numel(VariablesToCompare);

if isempty(Table2)
    Rows = cell(nVars + 1, 2);
    Rows(1, :) = {'Np', n_string(height(Table1))};
    for VarIdx = 1:nVars
        Var = VariablesToCompare{VarIdx};
        Rows{VarIdx+1, 1} = Var;
        Rows{VarIdx+1, 2} = cell_string(Table1.(Var), RoundTo, CheckIfNan);
    end
    StatTable = cell2table(Rows, 'VariableNames', {'Variable', GroupNames{1}});
    return
end

% run the stat per variable, then FDR-correct the p column
StatResults = nan(nVars, 4); % [stat, p, effect, df]
for VarIdx = 1:nVars
    Var = VariablesToCompare{VarIdx};
    if CheckIfNan
        StatResults(VarIdx, :) = nan_comparison(Table1.(Var), Table2.(Var));
    else
        StatResults(VarIdx, :) = unpaired_continuous_comparison(Table1.(Var), Table2.(Var), Stats);
    end
end
[~, ~, ~, P_FDR] = fdr_bh(StatResults(:, 2), Stats.Alpha, Stats.ttest.dep);
ExpectedDf = height(Table1) + height(Table2) - 2;

Rows = cell(nVars + 1, 4);
Rows(1, :) = {'Np', n_string(height(Table1)), n_string(height(Table2)), ''};
for VarIdx = 1:nVars
    Var = VariablesToCompare{VarIdx};
    V1 = Table1.(Var);
    V2 = Table2.(Var);
    Rows{VarIdx+1, 1} = Var;
    Rows{VarIdx+1, 2} = cell_string(V1, RoundTo, CheckIfNan);
    Rows{VarIdx+1, 3} = cell_string(V2, RoundTo, CheckIfNan);
    if CheckIfNan
        Rows{VarIdx+1, 4} = assemble_chi_string(StatResults(VarIdx, 1), P_FDR(VarIdx), StatResults(VarIdx, 3));
    else
        Df = StatResults(VarIdx, 4);
        DfToShow = NaN;
        if Df < ExpectedDf
            DfToShow = Df;
        end
        Rows{VarIdx+1, 4} = assemble_string(StatResults(VarIdx, 1), P_FDR(VarIdx), StatResults(VarIdx, 3), DfToShow);
    end
end

StatTable = cell2table(Rows, 'VariableNames', ...
    {'Variable', GroupNames{1}, GroupNames{2}, [GroupNames{1}, ' v ', GroupNames{2}]});
end


function S = cell_string(Values, RoundTo, CheckIfNan)
if CheckIfNan
    Count = nnz(~isnan(Values));
    S = [n_string(Count), ' (', pct_string(Count/numel(Values)), ')'];
else
    S = mean_sd_string(mean(Values, 'omitnan'), std(Values, 'omitnan'), RoundTo);
end
end



function StatResult = unpaired_continuous_comparison(Data1, Data2, StatsP)
% Returns [t, p, d, df] from an unpaired t-test.

Data1 = Data1(~isnan(Data1));
Data2 = Data2(~isnan(Data2));

if numel(Data1) < 2 || numel(Data2) < 2
    StatResult = [NaN, NaN, NaN, NaN];
    return
end

S = unpaired_ttest(Data1, Data2, StatsP);
StatResult = [S.t, S.p, S.cohenD, S.df];
end


function S = assemble_string(t, p, d, df)
% Compose an unpaired t-test fragment: "t_unpaired = 2.34, p = .032, d = .18".
% df is included only when finite (caller passes NaN to omit it) -- shown only
% when it differs from the expected sample-based value (e.g. Welch correction).
% Per-group N is reported in the table's header row, not in this fragment.

if ~isfinite(p)
    S = '';
    return
end
S = stat_fragment(struct('StatID', 't_unpaired', 't', t, 'p', p, 'd', d, 'N', [NaN; NaN]), ...
    'df', df);
end


function StatResult = nan_comparison(Data1, Data2)
% Returns [chi2, p, OR, 1] for a chi-squared test on whether values are
% present (non-NaN) across two groups.

Group = [ones(numel(Data1), 1); 2*ones(numel(Data2), 1)];
HasValue = ~isnan([Data1(:); Data2(:)]);

[Tbl, chi2, p] = crosstab(Group, HasValue);

OR = NaN;
if all(size(Tbl) == [2 2])
    OR = (Tbl(1, 2) * Tbl(2, 1)) / (Tbl(1, 1) * Tbl(2, 2));
end

StatResult = [chi2, p, OR, 1];
end


function S = assemble_chi_string(chi2, p, OR)
% Compose a chi-squared fragment: "chi2 = 4.12, p = .042, OR = 2.30".

if ~isfinite(p)
    S = '';
    return
end
S = ['chi2 = ', num_string(chi2), ', p ', p_relation_string(p), ', OR = ', num_string(OR)];
end
