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

clc

disp(['Out of an initial ', num2str(size(Metadata_OG, 1)), ' recordings, ',  ...
    num2str(size(Metadata, 1)), ' had at least ', num2str(Parameters.MinStageMinutes), ' min of clean REM sleep and were included in the analysis.' ...
    ' Recordings could be lost due to damaged/incomplete files, too many artefacts, or too little REM sleep.'])

disp(' ')

disp(['The final dataset included ', num2str(size(MetadataUnique, 1)), ' participants ', ...
    num2str(round(min(MetadataUnique.Age))) ' to ',  num2str(round(max(MetadataUnique.Age))) ...
    ' years old, ', num2str(nnz(strcmp(MetadataUnique.Sex, 'f'))), ' female. '...
    'Of these, ', num2str(nnz(strcmp(MetadataUnique.Group, 'ADHD'))), ' were diagnosed with ADHD (',...
    num2str(round(min(MetadataUnique.Age(strcmp(MetadataUnique.Group, 'ADHD'))))), '-' ...
    num2str(round(max(MetadataUnique.Age(strcmp(MetadataUnique.Group, 'ADHD'))))), ...
    ' years old, ', num2str( num2str(nnz(strcmp(MetadataUnique.Sex(strcmp(MetadataUnique.Group, 'ADHD')), 'f')))), ' female).'])


NINMetadataUnique = MetadataUnique(strcmp(MetadataUnique.Lab, 'NIN'), :);
[MetadataInsomnia, MetadataAdultControls] = match_participants(NINMetadataUnique, strcmp(NINMetadataUnique.Group, 'insomnia'), true, 1);

KISPIMetadataUnique = MetadataUnique(strcmp(MetadataUnique.Lab, 'KISPI'), :);
[MetadataADHD, MetadataKidsControls] = match_participants(KISPIMetadataUnique, strcmp(KISPIMetadataUnique.Group, 'ADHD'), true, 1);




% Wilcox test comparing patients and controls for the following variables

% 
VariablesToCompare = {'Age', 'TST', 'SleepEfficiency', 'TimeN1', 'PercN1', 'TimeN2', 'PercN2', 'TimeN3', 'PercN3', 'TimeR', 'PercR', 'SOL', 'REMLat', 'WASO'};

% CLAUDETODO: create a table, where each row is one of the above variables.
% Then theres the folowing columns: Variable | All (Mean +- STD) | ADHD |
% ADHC Controls | ADHD v Controls (stat, p, cohens d) | insomnia | insomnia
% controls | insomnia vs controls
% for the group columns, provide the mean and standard deviation. For the
% the stats column, provide the statitic, the p value, and cohen's d.
% also include an inital row with N for each group, leaving blank the
% stats. Use the function structure suggested below. Use the string
% functions you created saved in side functions/stats_disp

StatTableAll = stat_table(MetadataUnique, [], VariablesToCompare);
StatTableADHD = stat_table(MetadataADHD, MetadataKidsControls, VariablesToCompare);
StatTableInsomnia = stat_table(MetadataInsomnia, MetadataAdultControls, VariablesToCompare);

SleepTable = [StatTableAll, StatTableADHD(:, 2:end), StatTableInsomnia(:, 2:end)];

writetable(SleepTable, fullfile(StatsResultsFolder, 'SleepParameters_Table.csv'), 'WriteRowNames', true)



function StatTable = stat_table(Table1, Table2, VariablesToCompare, Stats)


if isempty(Table2)
% just provide the averages of table 1
end

% run this for all the variables, then do fdr correction for multiple
% comparisons. take advantage of the p values being the second element in
% the matrix of StatResult

AllStatResults = nan(numel(VariablesToCompare), 3);
for VarIdx = 1:numel(VariablesToCompare)
AllStatResults(VarIdx, :) = unpaired_continuous_comparison(Data1, Data2, Stats)

end

% assemble stat table, with all the cells being strings with all the info
end



function StatResult = unpaired_continuous_comparison(Data1, Data2, Stats)
% put here the stat, so I can switch it out if I want
% StatResult should be a vector, with [t, p, cohend] or whatever
% combination makes sense.


% for now, fll with wilcox


end

function StatString = assemble_string(StatResult);

% use the stat_disp functions, provide everything written out nicely for
% the table in a paper (e.g. 't = XXX, 'p = xxx')

end