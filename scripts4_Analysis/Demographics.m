% Demographics: age, sex, and group summary table, and standard sleep
% parameters per diagnostic group (HC, ADHD, insomnia).
% Loads CyclePeriodicActivity.mat for sleep parameters. Patients are
% age-matched to controls separately for each comparison using
% match_participants(), and unpaired t-tests (with FDR correction) are
% run on the matched pairs. The displayed mean+/-SD values are from the
% matched subsets; n for HC reflects the full pool.
% Outputs: Demographics_Table.csv and SleepParameters_Table.csv

clear
clc
close all

Parameters = analysisParameters();
CacheDir   = Parameters.Paths.Cache;
StatsP     = Parameters.Stats;
ResultsFolder = check_folder(fullfile(Parameters.Paths.Results, 'Stats'));

%%% Load and clean metadata (removes non-existing recordings, fixes sessions)
load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata')
[Metadata, MetadataUnique] = adjust_metadata(Metadata, true);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Age-match each patient group to HC

PatientGroups = {'ADHD', 'insomnia'};
Matched = struct();

for g = 1:numel(PatientGroups)
    Group = PatientGroups{g};
    % Keep only this patient group + HC
    IsRelevant = ismember(MetadataUnique.Group, {Group, 'HC'});
    Sub = MetadataUnique(IsRelevant, :);
    IsPatient = strcmp(Sub.Group, Group);
    [Matched.(Group).Patients, Matched.(Group).Controls] = ...
        match_participants(Sub, IsPatient, true, 1);
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Helper: format mean +/- SD

fmt = @(v) [num2str(round(mean(v, 'omitnan'), 1)), ...
            ' +/- ', num2str(round(std(v, 'omitnan'), 1))];

fmt_p = @(p) format_pvalue(p);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Demographics table: n, age, sex
%
% Columns: HC (full) | ADHD matched | p(ADHD-HC) | Insomnia matched | p(Ins-HC)

AllHC   = MetadataUnique(strcmp(MetadataUnique.Group, 'HC'), :);
MadHC   = Matched.ADHD.Controls;
MadPt   = Matched.ADHD.Patients;
MinsHC  = Matched.insomnia.Controls;
MinsPt  = Matched.insomnia.Patients;

% Age t-tests on matched pairs
tAge_ADHD = unpaired_ttest(MadHC.Age, MadPt.Age, StatsP);
tAge_Ins  = unpaired_ttest(MinsHC.Age, MinsPt.Age, StatsP);

DemoVars = {'n', 'Age mean+/-SD', 'Age range', 'Female / Male'};
DemoCols = {'HC', 'ADHD', 'p (ADHD-HC)', 'Insomnia', 'p (Ins-HC)'};
DemoData = cell(numel(DemoVars), numel(DemoCols));

% HC (full pool)
DemoData{1,1} = num2str(height(AllHC));
DemoData{2,1} = fmt(AllHC.Age);
DemoData{3,1} = [num2str(round(min(AllHC.Age),1)), '-', num2str(round(max(AllHC.Age),1))];
DemoData{4,1} = sex_string(AllHC.Sex);

% ADHD matched
DemoData{1,2} = num2str(height(MadPt));
DemoData{2,2} = fmt(MadPt.Age);
DemoData{3,2} = [num2str(round(min(MadPt.Age),1)), '-', num2str(round(max(MadPt.Age),1))];
DemoData{4,2} = sex_string(MadPt.Sex);

% p ADHD vs matched HC
DemoData{1,3} = [num2str(height(MadHC)), ' matched'];
DemoData{2,3} = [fmt(MadHC.Age), '  p=', fmt_p(tAge_ADHD.p)];
DemoData{3,3} = '';
DemoData{4,3} = sex_string(MadHC.Sex);

% Insomnia matched
DemoData{1,4} = num2str(height(MinsPt));
DemoData{2,4} = fmt(MinsPt.Age);
DemoData{3,4} = [num2str(round(min(MinsPt.Age),1)), '-', num2str(round(max(MinsPt.Age),1))];
DemoData{4,4} = sex_string(MinsPt.Sex);

% p Insomnia vs matched HC
DemoData{1,5} = [num2str(height(MinsHC)), ' matched'];
DemoData{2,5} = [fmt(MinsHC.Age), '  p=', fmt_p(tAge_Ins.p)];
DemoData{3,5} = '';
DemoData{4,5} = sex_string(MinsHC.Sex);

DemoTable = array2table(DemoData, 'VariableNames', DemoCols, 'RowNames', DemoVars);
disp('=== Demographics ===')
disp(DemoTable)
writetable(DemoTable, fullfile(ResultsFolder, 'Demographics_Table.csv'), 'WriteRowNames', true)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Sleep parameters table
%
% Rows: sleep parameters. Columns: HC | ADHD | p(ADHD-HC) | Insomnia | p(Ins-HC)
% Values are mean+/-SD from matched subsets; p-values are FDR-corrected
% across sleep parameters within each comparison.

SleepParams = {'TST',       'SleepEfficiency', 'PercREM', ...
               'PercN3',    'SOL',             'REMLat',            'WASO'};
SleepLabels = {'TST (min)', 'Sleep efficiency (%)', 'REM (%)', ...
               'N3 (%)',    'SOL (min)',        'REM latency (min)', 'WASO (min)'};
nParams     = numel(SleepParams);

% Pull sleep parameter matrices for each matched group
[DataHC_ADHD, DataADHD]  = get_sleep_matrix(MadHC,  MadPt,  SleepParams);
[DataHC_Ins,  DataIns]   = get_sleep_matrix(MinsHC, MinsPt, SleepParams);

% T-tests (FDR across sleep parameters within each comparison)
tSleep_ADHD = unpaired_ttest(DataHC_ADHD, DataADHD, StatsP);
tSleep_Ins  = unpaired_ttest(DataHC_Ins,  DataIns,  StatsP);

SleepCols = {'HC', 'ADHD', 'p (ADHD-HC)', 'Insomnia', 'p (Ins-HC)'};
SleepData = cell(nParams, numel(SleepCols));

for p = 1:nParams
    SleepData{p, 1} = fmt_col(DataHC_ADHD(:,p));   % HC from ADHD comparison
    SleepData{p, 2} = fmt_col(DataADHD(:,p));
    SleepData{p, 3} = fmt_p(tSleep_ADHD.p_fdr(p));
    SleepData{p, 4} = fmt_col(DataIns(:,p));
    SleepData{p, 5} = fmt_p(tSleep_Ins.p_fdr(p));
end

SleepTable = array2table(SleepData, 'VariableNames', SleepCols, 'RowNames', SleepLabels);
disp('=== Sleep Parameters ===')
disp(SleepTable)
writetable(SleepTable, fullfile(ResultsFolder, 'SleepParameters_Table.csv'), 'WriteRowNames', true)

disp(['Tables saved to ', ResultsFolder])


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function [DataCtrl, DataPt] = get_sleep_matrix(CtrlMeta, PtMeta, SleepParams)
nP = numel(SleepParams);
nCtrl = height(CtrlMeta);
nPt   = height(PtMeta);
DataCtrl = nan(nCtrl, nP);
DataPt   = nan(nPt, nP);
for p = 1:nP
    Col = SleepParams{p};
    if ismember(Col, CtrlMeta.Properties.VariableNames)
        v = CtrlMeta.(Col);
        v(v <= 0) = nan;
        DataCtrl(:, p) = v;
    end
    if ismember(Col, PtMeta.Properties.VariableNames)
        v = PtMeta.(Col);
        v(v <= 0) = nan;
        DataPt(:, p) = v;
    end
end
end


function s = fmt_col(v)
v = v(~isnan(v) & v > 0);
if isempty(v)
    s = 'n/a';
else
    s = [num2str(round(mean(v), 1)), ' +/- ', num2str(round(std(v), 1))];
end
end


function s = format_pvalue(p)
if isnan(p)
    s = 'n/a';
elseif p < 0.001
    s = '<0.001';
else
    s = num2str(round(p, 3));
end
end


function s = sex_string(Sex)
if iscell(Sex)
    nF = sum(strcmp(Sex, 'f'));
    nM = sum(strcmp(Sex, 'm'));
else
    nF = sum(Sex == 'f');
    nM = sum(Sex == 'm');
end
s = [num2str(nF), ' / ', num2str(nM)];
end
