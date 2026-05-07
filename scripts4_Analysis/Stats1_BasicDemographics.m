clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Prepare stats table

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata');
[Metadata] = adjust_metadata(Metadata, true);

MetadataStat = Metadata;

MetadataStat.AgeGroup = 1+double(MetadataStat.Age > 20); % little hack to make it 1 and 2
AgeGroupLabels = {'Kids', 'Adults'};

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % make HC the reference category by renaming it to sort first alphabetically
MetadataStat.Participant = categorical(MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
% MetadataStat.Group = categorical(MetadataStat.Group);
MetadataStat.RecordingIndex = categorical(MetadataStat.RecordingIndex);

MetadataStat.HasIota = categorical(~isnan(MetadataStat.R_PeakFrequency_Iota));

%%

clc

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota'};

FormulaString = ' ~ Sex + Age + Group + (1|Participant)';
% FormulaString = ' ~ Sex + Age + (1|Participant)';

for AgeIdx = 1:2
MetadataSplit = MetadataStat(MetadataStat.AgeGroup == AgeIdx, :);
PatientIndexes = ~strcmp(MetadataSplit.Group, 'AA');
MetadataSplit.Group(PatientIndexes) = repmat({'patients'}, nnz(PatientIndexes), 1);
MetadataSplit.Group = categorical(MetadataSplit.Group);


    disp('   ')
disp(['********* ', AgeGroupLabels{AgeIdx}, ' **************'])
for MeasureIdx = 1:numel(Measures)
    formula = [Measures{MeasureIdx}, FormulaString];
    Model = fitlme(MetadataSplit, formula);

    disp('   ')
    disp(['____________________ ', Measures{MeasureIdx}, ' ____________________'])
    disp(formula)
    disp_mixed_stat(Model, 'Age')
    disp_mixed_stat(Model, 'Group_patients')
    disp_mixed_stat(Model, 'Sex_m')
end

end