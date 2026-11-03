% Optional convenience runner. Each section script also runs independently.
% Twin results remain separate in scripts5_Twins/Results6_Twins.m.
ResultsScripts = { ...
    'Results2_MeasurementStability'; ...
    'Results3_REMSpecificity'; ...
    'Results3_1_WakeVsREM'; ...
    'Results4_AgeEffects'; ...
    'Results4_1_REMCycles'; ...
    'Results4_2_GroupDifferences'; ...
    'Results5_TopographyVariants'};
ResultsScriptFolder = fileparts(mfilename('fullpath'));
AllResultsText = {};
AllReportText = {};
for ResultsScriptIdx = 1:numel(ResultsScripts)
    run(fullfile(ResultsScriptFolder,[ResultsScripts{ResultsScriptIdx},'.m']))
    AllResultsText = [AllResultsText;ResultsText];
    AllReportText{end+1} = ReportText;
end
ResultsText = AllResultsText;
ReportText = strjoin(AllReportText,newline);
File = fopen(fullfile(ResultsTextOutputFolder,'Results_Text_output.txt'),'w','n','UTF-8');
fprintf(File,'%s\n',ReportText);
fclose(File);
save(fullfile(ResultsTextOutputFolder,'Results_Text_results.mat'),'ResultsText','Parameters');
