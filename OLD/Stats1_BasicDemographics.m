clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Prepare stats table

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
CacheName = 'CyclePeriodicActivity.mat';

load(fullfile(CacheDir, CacheName), 'Metadata');
[Metadata] = adjust_metadata(Metadata, true);
Metadata.AgeGroup = 1+double(Metadata.Age > 20); % little hack to make it 1 and 2
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);
MetadataStat = Metadata;

AgeGroupLabels = {'Kids', 'Adults', 'All'};

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % make HC the reference category by renaming it to sort first alphabetically
MetadataStat.Participant = categorical(MetadataStat.Participant);
MetadataStat.Session = categorical(MetadataStat.Session);
MetadataStat.Sex = categorical(MetadataStat.Sex);
% MetadataStat.Group = categorical(MetadataStat.Group);
MetadataStat.RecordingIndex = categorical(MetadataStat.RecordingIndex);


%% Main stats

clc

Measures = {'R_PeakBandwidth_Iota', 'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', 'HasIota', 'TST', 'TimeREM', 'PercREM', 'REMLat', 'NumCycles', 'MeanREMBoutDur'};

FormulaString = ' ~ Sex + Age + Group + (1|Participant)';
% FormulaString = ' ~ Sex + Age + (1|Participant)';

for AgeIdx = 1:3
    if AgeIdx < 3
    MetadataSplit = MetadataStat(MetadataStat.AgeGroup == AgeIdx, :);
        PatientIndexes = ~strcmp(MetadataSplit.Group, 'AA');
    MetadataSplit.Group(PatientIndexes) = repmat({'patients'}, nnz(PatientIndexes), 1);
    FS = FormulaString;
    else
        MetadataSplit = MetadataStat;
                    FS = replace(FormulaString, '+ Group', '');

    end

    MetadataSplit.Group = categorical(MetadataSplit.Group);
MetadataSplit.Age = MetadataSplit.Age - mean(MetadataSplit.Age);

    disp('   ')
    disp(['********* ', AgeGroupLabels{AgeIdx}, ' **************'])
    for MeasureIdx = 1:numel(Measures)
        formula = [Measures{MeasureIdx}, FS];

        if strcmp(Measures{MeasureIdx}, 'HasIota')
            Model = fitglme(MetadataSplit, formula, 'Distribution','Binomial');
        else
            Model = fitlme(MetadataSplit, formula);
        end

        disp('   ')
        disp(['____________________ ', Measures{MeasureIdx}, ' ____________________'])
        disp(formula)
        disp_mixed_stat(Model, 'Age')
        disp_mixed_stat(Model, 'Group_patients')
        disp_mixed_stat(Model, 'Sex_m')
    end
 % TODO: save text file with all the model outputs?
end


%% double check adhd effect

  MetadataSplit = Metadata(Metadata.AgeGroup == 1, :);
MetadataUnique = unique_metadata(MetadataSplit, 'Participant', false, 'TimeREM');
  [MetadataADHD, MetadataControls] = match_participants(MetadataUnique, strcmp(MetadataUnique.Group, 'ADHD'), false, 1);

  MatchedMetadata = [MetadataADHD(:, 1:end-1); MetadataControls];
 [tbl2, chi2, p] = crosstab(categorical(MatchedMetadata.Group), categorical(MatchedMetadata.HasIota))