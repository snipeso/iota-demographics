% Group differences on REM sleep iota activity

%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
SkipFirstCycle = false; % true excludes cycle 1 from cycle-power models and correlations

StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Group differences on REM sleep iota activity';
DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = Parameters.Labels.DatasetLabels;


%% Group differences on REM sleep iota activity

section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[~, MetadataUnique] = adjust_metadata(Metadata);

[MetadataUniqueMale, MetadataUniqueFemale] = match_participants(MetadataUnique(~isnan(MetadataUnique.R_PeakAmplitude_Iota), :), strcmp(MetadataUnique.Sex(~isnan(MetadataUnique.R_PeakAmplitude_Iota)), 'm'), false, 2);

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
Metadata = adjust_metadata(Metadata);

AllCycleData = adjust_cycle_data(AllCycleData, Metadata);

if SkipFirstCycle
    CycleKeep = AllCycleData.CycleIdx ~= 1;
else
    CycleKeep = true(height(AllCycleData), 1);
end


load(fullfile(CacheDir, 'Transitions.mat'), ...
    'SigmoidsIntoREM', 'MetadataUnique')

section_header('Group and age effects on peak properties')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
PeakMeasureKeys = {'Frequency', 'Amplitude', 'Bandwidth'}; % struct keys for stored models
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';

MetadataStat = Metadata;
% Frequency is the anchor for "this recording has an iota peak": wherever the
% peak frequency is undefined, null the amplitude and bandwidth too, so all
% three peak-property models run on exactly the same recordings (consistent
% missingness). No amplitude-threshold filtering is applied here.
NoPeak = isnan(MetadataStat.R_PeakFrequency_Iota);
MetadataStat.R_PeakAmplitude_Iota(NoPeak) = nan;
MetadataStat.R_PeakBandwidth_Iota(NoPeak) = nan;

MetadataStat.Group(strcmp(MetadataStat.Group, 'HC')) = {'AA'}; % HC sorts first

% Prevalence outcome: TRUE if a REM iota peak was detected on this recording.
MetadataStat.HasIota = double(~isnan(MetadataStat.R_PeakFrequency_Iota));
MetadataStat.HasIota(isnan(MetadataStat.R_Power_Theta)) = nan;


DemoModels = struct(); % store fitted models for the manuscript-paragraph assembly

for DatasetIdx = 1:numel(DatasetGroups)
    DatasetGroup = DatasetGroups{DatasetIdx};
    ModelMetadata = MetadataStat(ismember(MetadataStat.Dataset, ...
        Parameters.Datasets.(DatasetGroup)), :);
    ModelMetadata.Age = ModelMetadata.Age - mean(ModelMetadata.Age, 'omitnan');
    % Make categorical *after* subsetting so unused levels (e.g.,
    % 'insomnia' in the KISPI subset) don't leave empty columns in the
    % design matrix and cause rank deficiency.
    ModelMetadata.Participant = removecats(categorical(ModelMetadata.Participant));
    ModelMetadata.Sex   = removecats(categorical(ModelMetadata.Sex));
    ModelMetadata.Group = removecats(categorical(ModelMetadata.Group));
    DemoModels.(DatasetGroup) = struct();

    % (i) Continuous peak measures
    for MeasureIdx = 1:numel(PeakMeasures)
        formula = [PeakMeasures{MeasureIdx}, DemoFormulaBase];
        try
            DemoLME = fitlme(ModelMetadata, formula);
        catch ME
            fprintf('  %s: model failed (%s)\n', PeakMeasures{MeasureIdx}, ME.message);
            continue
        end
        MeasureKey = PeakMeasureKeys{MeasureIdx};
        DemoModels.(DatasetGroup).(MeasureKey) = DemoLME;
    end

    % (ii) Prevalence: binomial GLMM on HasIota
    formula = ['HasIota', DemoFormulaBase];
    try
        DemoGLME = fitglme(ModelMetadata, formula, 'Distribution', 'Binomial');
    catch ME
        fprintf('  HasIota: model failed (%s)\n', ME.message);
        continue
    end
    DemoModels.(DatasetGroup).Prevalence = DemoGLME;
end

ModelsToSave = cell(0, 1);
ModelLabels = strings(0, 1);
for DatasetIdx = 1:numel(DatasetGroups)
    DatasetGroup = DatasetGroups{DatasetIdx};
    DatasetModels = DemoModels.(DatasetGroup);
    ModelsToSave = [ModelsToSave; struct2cell(DatasetModels)];
    ModelLabels = [ModelLabels; DatasetLabels.(DatasetGroup) + " - " + string(fieldnames(DatasetModels))];
end
save_model(ModelsToSave, fullfile(StatsResultsFolder, 'Results4_2_GroupDifferences_models.txt'), ModelLabels);

% Assemble the mixed-model findings and their statistical fragments.
DemoParagraphs = demographic_text(DemoModels, DatasetLabels);
Subheadings = {'Age effects', 'Sex effects', 'ADHD effects', 'Insomnia effects'};
DemoRows = [repmat({Heading}, numel(Subheadings), 1), Subheadings(:), DemoParagraphs(:)];
ResultsText = DemoRows(1:2, :);



% Match males to females by age (sex ignored in the matcher, so the patient
% group is males and the control group the age-matched females).

AmpMeasures = {'R_PeakAmplitude_Iota'};

for MeasureIdx = 1:size(AmpMeasures, 1)
    Col = AmpMeasures{MeasureIdx};
    StageName = extractBefore(Col, '_');
    MaleData = MetadataUniqueMale.(Col)(~isnan(MetadataUniqueMale.([StageName, '_Power_Theta'])));
    FemaleData = MetadataUniqueFemale.(Col)(~isnan(MetadataUniqueFemale.([StageName, '_Power_Theta'])));
    SSex = unpaired_ttest(MaleData, FemaleData, Stats);
    ResultsText(end+1, :) = {Heading, 'Age-matched sex comparison', ...
        sprintf('(male: %s pp; female: %s pp; %s, Np = %s)', ...
        mean_sd_string(SSex.mean1, SSex.std1), mean_sd_string(SSex.mean2, SSex.std2), ...
        stat_fragment(SSex, 'NLabel', ''), n_string(sum(SSex.N)))};
end

ResultsText = [ResultsText; DemoRows(3:end, :)];

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_2_GroupDifferences.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);

function DemoParagraphs = demographic_text(DemoModels, DatasetLabels)
ReportMeasures = {'Prevalence', 'Frequency', 'Amplitude', 'Bandwidth'};
ReportLongNames = {'the prevalence of iota', 'iota peak frequency', 'iota peak amplitude', 'iota peak bandwidth'};
ReportShortNames = {'prevalence', 'frequency', 'amplitude', 'bandwidth'};
ZurichCohort = sprintf('the %s children''s dataset', DatasetLabels.KISPI);
AmsterdamCohort = sprintf('the %s adult dataset', DatasetLabels.NIN);
% Paragraph, dataset, coefficient, factor, contrast, mention dataset, dataset name.
ReportSentences = { ...
    1, 'KISPI', 'Age', 'age', '', true, ZurichCohort; ...
    1, 'NIN', 'Age', 'age', '', true, AmsterdamCohort; ...
    2, 'KISPI', 'Sex_m', 'sex', 'female as reference', true, ZurichCohort; ...
    2, 'NIN', 'Sex_m', 'sex', 'female as reference', true, AmsterdamCohort; ...
    3, 'KISPI', 'Group_ADHD', 'ADHD', 'ADHD minus controls', false, ZurichCohort; ...
    4, 'NIN', 'Group_insomnia', 'insomnia', 'insomnia minus controls', false, AmsterdamCohort};
DemoParagraphs = {'', '', '', ''};
for ReportSentenceIdx = 1:size(ReportSentences, 1)
    ReportDatasetModels = DemoModels.(ReportSentences{ReportSentenceIdx, 2});
    ReportCoefficient = ReportSentences{ReportSentenceIdx, 3};
    ReportFactor = ReportSentences{ReportSentenceIdx, 4};
    ReportContrast = ReportSentences{ReportSentenceIdx, 5};
    ReportMentionDataset = ReportSentences{ReportSentenceIdx, 6};
    ReportDatasetName = ReportSentences{ReportSentenceIdx, 7};
    ReportFound = false(1, numel(ReportMeasures));
    ReportSignificant = false(size(ReportFound));
    ReportStats = cell(size(ReportFound));
    for ReportMeasureIdx = 1:numel(ReportMeasures)
        if ~isfield(ReportDatasetModels, ReportMeasures{ReportMeasureIdx}); continue; end
        ReportModel = ReportDatasetModels.(ReportMeasures{ReportMeasureIdx});
        ReportRow = strcmp(ReportModel.Coefficients.Name, ReportCoefficient);
        if ~any(ReportRow); continue; end
        ReportFound(ReportMeasureIdx) = true;
        ReportSignificant(ReportMeasureIdx) = ReportModel.Coefficients.pValue(ReportRow) < 0.05;
        ReportStats{ReportMeasureIdx} = strrep(lme_term_fragment(ReportModel, ReportCoefficient), ...
            'beta = ', [char(946), ' = ']);
    end
    if ~any(ReportFound)
        ReportSentence = sprintf('No %s model could be fit in %s.', ReportFactor, ReportDatasetName);
    elseif any(ReportSignificant)
        ReportIndices = find(ReportFound & ReportSignificant);
        ReportParts = cell(1, numel(ReportIndices));
        for ReportPartIdx = 1:numel(ReportIndices)
            ReportMeasureIdx = ReportIndices(ReportPartIdx);
            ReportStat = ReportStats{ReportMeasureIdx};
            if ReportPartIdx == 1 && ~isempty(ReportContrast)
                ReportStat = [ReportContrast, ': ', ReportStat];
            end
            ReportParts{ReportPartIdx} = [ReportLongNames{ReportMeasureIdx}, ' (', ReportStat, ')'];
        end
        if ReportMentionDataset
            ReportSentence = ['In ', ReportDatasetName, ', there was a significant effect of ', ...
                ReportFactor, ' on', newline, strjoin(ReportParts, [',', newline])];
        else
            ReportSentence = ['There was a significant effect of ', ReportFactor, ' on', ...
                newline, strjoin(ReportParts, [',', newline])];
        end
        ReportIndices = find(ReportFound & ~ReportSignificant);
        if ~isempty(ReportIndices)
            ReportParts = cell(1, numel(ReportIndices));
            for ReportPartIdx = 1:numel(ReportIndices)
                ReportMeasureIdx = ReportIndices(ReportPartIdx);
                ReportParts{ReportPartIdx} = [ReportShortNames{ReportMeasureIdx}, ' (', ReportStats{ReportMeasureIdx}, ')'];
            end
            if numel(ReportParts) == 1
                ReportNonSignificantText = ReportParts{1};
            else
                ReportNonSignificantText = [strjoin(ReportParts(1:end-1), [',', newline]), ...
                    ',', newline, 'or ', ReportParts{end}];
            end
            ReportSentence = [ReportSentence, ',', newline, 'but not', newline, ReportNonSignificantText];
        end
        ReportSentence = [ReportSentence, '.'];
    else
        ReportIndices = find(ReportFound);
        ReportParts = cell(1, numel(ReportIndices));
        for ReportPartIdx = 1:numel(ReportIndices)
            ReportMeasureIdx = ReportIndices(ReportPartIdx);
            ReportParts{ReportPartIdx} = [ReportShortNames{ReportMeasureIdx}, ': ', ReportStats{ReportMeasureIdx}];
        end
        if ReportMentionDataset
            ReportSentence = ['The effect of ', ReportFactor, ' was not significant in ', ReportDatasetName, ...
                newline, '(', strjoin(ReportParts, '; '), ').'];
        else
            ReportSentence = ['The effect of ', ReportFactor, ' was not significant for any measure', ...
                newline, '(', strjoin(ReportParts, '; '), ').'];
        end
    end
    ReportParagraphIdx = ReportSentences{ReportSentenceIdx, 1};
    if isempty(DemoParagraphs{ReportParagraphIdx})
        DemoParagraphs{ReportParagraphIdx} = ReportSentence;
    else
        DemoParagraphs{ReportParagraphIdx} = [DemoParagraphs{ReportParagraphIdx}, newline, newline, ReportSentence];
    end
end
end

function ReportText = display_paper_text(Heading, ResultsText)
Parts = {};
PreviousSubheading = '';
for LineIdx = 1:size(ResultsText, 1)
    if ~strcmp(ResultsText{LineIdx, 2}, PreviousSubheading)
        Parts{end+1} = sprintf('\n--- %s ---\n', ResultsText{LineIdx, 2});
        PreviousSubheading = ResultsText{LineIdx, 2};
    end
    Parts{end+1} = ResultsText{LineIdx, 3};
end
ReportBody = strjoin(Parts, newline);
ReportText = sprintf('%s\n%s', Heading, ReportBody);
fprintf('%s\n', ReportBody);
end
