% Bern Twins Dataset
% Sex and zygosity summary table, and standard sleep parameters
% per twin type (MZ and DZ).
% Demographics (sex, n) are loaded from TwinSpecparam.mat. Sleep parameters
% (TST, sleep efficiency, % REM, % N3, SOL, REM latency, WASO) are computed
% by loading each individual specparam file, which contains Scoring and EpochLength.
% Outputs: Demographics_Table.csv and SleepParameters_Table.csv in the cache folder.

clear
clc
close all

Parameters      = twinParameters();
CacheDir        = Parameters.Paths.Cache;
SourceSpecparam = Parameters.Paths.Specparam;

ResultsFolder = check_folder(fullfile(Parameters.Paths.Results, 'Stats'));
section_header('Bern Twins Dataset');

%%% Load peak metadata (produced by Analysis1_Twins)
load(fullfile(CacheDir, 'TwinSpecparam.mat'), 'MetadataStruct')
Metadata    = [MetadataStruct.Twin1];
Groups      = {'MZ', 'DZ'};
ZygCodes    = [1,    2];
nGroups     = numel(Groups);

Ages = readtable(fullfile(Parameters.Paths.Metadata, "AgeOverview.xlsx"));

% save ages
nPairs = size(Metadata, 1);
Metadata.Age = nan(nPairs, 1);
for PairIdx = 1:nPairs
    Metadata.Age(PairIdx) = Ages.Time1DecAge(Ages.ID==str2double(Metadata.ID{PairIdx}));
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Demographics table: n, sex

DemoVars = {'Twin pairs', 'Female / Male', 'age'};
DemoData = cell(numel(DemoVars), nGroups);

for g = 1:nGroups
    Rows  = Metadata.Zygosity == ZygCodes(g);
    Sexes = Metadata.Sex(Rows);
    if iscell(Sexes)
        nF = sum(strcmpi(Sexes, 'ff') | strcmpi(Sexes, 'female'));
        nM = sum(strcmpi(Sexes, 'mm') | strcmpi(Sexes, 'male'));
    else
        nF = sum(Sexes == 1); % assume 1=female coding if numeric
        nM = sum(Sexes == 2);
    end
    DemoData{1, g} = num2str(sum(Rows));
    DemoData{2, g} = [num2str(nF), ' / ', num2str(nM)];
    DemoData{3, g} = [num2str(round(mean(Metadata.Age(Rows)), 1)), '+-' num2str(round(std(Metadata.Age(Rows)), 1))];
end

DemoTable = array2table(DemoData, ...
    'VariableNames', Groups, 'RowNames', DemoVars);
disp('=== Demographics ===')
disp(DemoTable)
writetable(DemoTable, fullfile(ResultsFolder, 'Demographics_Table.csv'), ...
    'WriteRowNames', true)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Sleep parameters: load from individual specparam files

SleepParamFields = {'TST', 'SleepEfficiency', 'PercREM', 'PercN3', ...
                    'SOL', 'REMLat',           'WASO'};
SleepLabels      = {'TST (min)', 'Sleep efficiency (%)', 'REM (%)', 'N3 (%)', ...
                    'SOL (min)', 'REM latency (min)',    'WASO (min)'};
nParams          = numel(SleepParamFields);

AllFiles     = Metadata.File;
AllZygosity  = Metadata.Zygosity;
nRecordings  = numel(AllFiles);
SourceFiles  = oscip.list_filenames(SourceSpecparam, '.mat');

SleepSummary = nan(nRecordings, nParams);

for FileIdx = 1:nRecordings
    TwinFile = AllFiles{FileIdx};
    MatchIdx = find(contains(SourceFiles, TwinFile), 1);
    if isempty(MatchIdx)
        continue
    end
    load(fullfile(SourceSpecparam, SourceFiles{MatchIdx}), 'Scoring', 'EpochLength')
    if all(isnan(Scoring))
        continue
    end
    H = sprep.scoring.standard_hypnogram_parameters(Scoring, EpochLength);
    SleepSummary(FileIdx, 1) = H.TST;
    SleepSummary(FileIdx, 2) = H.SleepEfficiency;
    SleepSummary(FileIdx, 3) = H.PercREM;
    SleepSummary(FileIdx, 4) = H.PercN3;
    SleepSummary(FileIdx, 5) = H.SOL;
    if isfield(H, 'REMLat') && ~isnan(H.REMLat)
        SleepSummary(FileIdx, 6) = H.REMLat;
    end
    SleepSummary(FileIdx, 7) = H.WASO;
end

SleepData = cell(nParams, nGroups);
for g = 1:nGroups
    Rows = AllZygosity == ZygCodes(g);
    for p = 1:nParams
        Vals = SleepSummary(Rows, p);
        Vals = Vals(Vals > 0 & ~isnan(Vals));
        if isempty(Vals)
            SleepData{p, g} = 'n/a';
        else
            SleepData{p, g} = [num2str(round(mean(Vals), 1)), ...
                               ' +/- ', num2str(round(std(Vals), 1))];
        end
    end
end

SleepTable = array2table(SleepData, ...
    'VariableNames', Groups, 'RowNames', SleepLabels);
disp('=== Sleep Parameters ===')
disp(SleepTable)
writetable(SleepTable, fullfile(ResultsFolder, 'SleepParameters_Table.csv'), ...
    'WriteRowNames', true)

disp(['Tables saved to ', ResultsFolder])
