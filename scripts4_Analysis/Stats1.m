%%

clc

MetadataStat = Metadata;
MetadataStat.R_PeakFrequency_Iota(MetadataStat.R_PeakAmplitude_Iota<Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakBandwidth_Iota(MetadataStat.R_PeakAmplitude_Iota<Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakFrequency_Beta(MetadataStat.R_PeakAmplitude_Beta<Parameters.AmplitudeThreshold) = nan;
MetadataStat.R_PeakBandwidth_Beta(MetadataStat.R_PeakAmplitude_Beta<Parameters.AmplitudeThreshold) = nan;

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % hack so its reference category
% make categorical (removes the interpetable names, but makes sure the
% order is correct, so that the first category is the "baseline" kind).
% Also selects the categories to be considered.
MetadataStat.Participant = categorical( MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
MetadataStat.Group = categorical(MetadataStat.Group);

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota'};
% Measures = {'R_PeakBandwidth_Beta', 'R_PeakAmplitude_Beta', 'R_PeakFrequency_Beta'};
FormulaString =  ' ~ Sex + Age + Group + (1|Participant)';


% TODO: run top down model reduction, Age*Sex*Group v Age*Sex + Age*Group + Sex*Group)
% Split into <20 and > 20, do ADHD and insomnia seperately

for MeasureIdx = 1:numel(Measures)
    formula = [Measures{MeasureIdx}, FormulaString];
    Model = fitlme(MetadataStat, formula);

    % Display the model summary
    disp('   ')
    disp('   ')
    disp(['____________________ ', Measures{MeasureIdx}, ' ____________________'])
    disp(formula)
    disp_mixed_stat(Model, 'Age')
    disp_mixed_stat(Model, 'Group_ADHD')
    disp_mixed_stat(Model, 'Group_insomnia')
    disp_mixed_stat(Model, 'Sex_m')
     % disp_mixed_stat(Model, 'Sex_m:Age')
end

%% Follow up: ADHD vs controls iota bandwdiths

[MetadataPatients, MetadataControls] = match_participants(MetadataUnique_OG, strcmp(MetadataUnique_OG.Group, 'ADHD'), true);          

[h, p, c, stats] = ttest2(MetadataControls.R_PeakBandwidth_Iota, MetadataPatients.R_PeakBandwidth_Iota);



%% ICC

Matrix = [Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota];

Threshold = .1;
Matrix(any(isnan(Matrix), 2) | Metadata1.R_PeakAmplitude_Iota < Threshold | Metadata2.R_PeakAmplitude_Iota < Threshold, :) = [];
% Matrix(any(isnan(Matrix), 2) | Metadata1.R_PeakAmplitude_Iota > Threshold | Metadata2.R_PeakAmplitude_Iota > Threshold, :) = [];

[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix, 'A-1', .05);

disp(['ICC: ', num2str(round(ICCValue,2)), ' [', num2str(round(LowerCI, 2)), '-', num2str(round(UpperCI, 2)), ']'])

