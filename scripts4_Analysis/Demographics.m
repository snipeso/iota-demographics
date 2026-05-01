% Demographics: age, sex, and group summary table, and standard sleep
% parameters per diagnostic group (HC, ADHD, insomnia).
% Loads CyclePeriodicActivity.mat, which contains one Metadata row per
% recording with both demographic and sleep parameters. One row per unique
% participant is retained (session 2 preferred over session 1).
% Outputs: Demographics_Table.csv and SleepParameters_Table.csv in the cache folder.

clear
clc
close all

Parameters = analysisParameters();
CacheDir   = Parameters.Paths.Cache;

%%% Load metadata with sleep parameters (produced by Analysis3_PowerByCycles)
load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata')

%%% One row per participant, preferring session 2
MetadataUnique = unique_metadata(Metadata, 'Participant', false, Parameters.PreferSession2);

Groups      = {'HC',  'ADHD',  'insomnia'};
GroupLabels = {'HC',  'ADHD',  'Insomnia'};
nGroups     = numel(Groups);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Demographics table: n, age, sex

DemoVars = {'n', 'Age mean SD', 'Age range', 'Female Male'};
DemoData = cell(numel(DemoVars), nGroups);

for g = 1:nGroups
    Rows  = strcmp(MetadataUnique.Group, Groups{g});
    Ages  = MetadataUnique.Age(Rows);
    Sexes = MetadataUnique.Sex(Rows);
    if iscell(Sexes)
        nF = sum(strcmp(Sexes, 'f'));
        nM = sum(strcmp(Sexes, 'm'));
    else
        nF = sum(Sexes == 'f');
        nM = sum(Sexes == 'm');
    end
    DemoData{1, g} = num2str(sum(Rows));
    DemoData{2, g} = [num2str(round(mean(Ages, 'omitnan'), 1)), ...
                      ' +/- ', num2str(round(std(Ages, 'omitnan'), 1))];
    DemoData{3, g} = [num2str(round(min(Ages), 1)), '-', ...
                       num2str(round(max(Ages), 1))];
    DemoData{4, g} = [num2str(nF), ' / ', num2str(nM)];
end

DemoTable = array2table(DemoData, ...
    'VariableNames', GroupLabels, 'RowNames', DemoVars);
disp('=== Demographics ===')
disp(DemoTable)
writetable(DemoTable, fullfile(CacheDir, 'Demographics_Table.csv'), ...
    'WriteRowNames', true)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Sleep parameters table (mean +/- SD per group)

SleepParams = {'TST',       'SleepEfficiency', 'PercREM', ...
               'PercN3',    'SOL',             'REMLat', 'WASO'};
SleepLabels = {'TST (min)', 'Sleep efficiency (%)', 'REM (%)', ...
               'N3 (%)',    'SOL (min)',         'REM latency (min)', 'WASO (min)'};
nParams     = numel(SleepParams);

SleepData = cell(nParams, nGroups);

for g = 1:nGroups
    Rows = strcmp(MetadataUnique.Group, Groups{g});
    for p = 1:nParams
        ColName = SleepParams{p};
        if ~ismember(ColName, MetadataUnique.Properties.VariableNames)
            SleepData{p, g} = 'n/a';
            continue
        end
        Vals = MetadataUnique.(ColName)(Rows);
        Vals = Vals(Vals > 0 & ~isnan(Vals)); % exclude unfilled zeros
        if isempty(Vals)
            SleepData{p, g} = 'n/a';
        else
            SleepData{p, g} = [num2str(round(mean(Vals), 1)), ...
                               ' +/- ', num2str(round(std(Vals), 1))];
        end
    end
end

SleepTable = array2table(SleepData, ...
    'VariableNames', GroupLabels, 'RowNames', SleepLabels);
disp('=== Sleep Parameters ===')
disp(SleepTable)
writetable(SleepTable, fullfile(CacheDir, 'SleepParameters_Table.csv'), ...
    'WriteRowNames', true)

disp(['Tables saved to ', CacheDir])
