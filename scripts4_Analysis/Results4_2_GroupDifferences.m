% Group differences on REM sleep iota activity

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
SkipFirstCycle = false; % true excludes cycle 1 from cycle-power models and correlations

StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Optional output-folder override.
if exist('ResultsTextOutputFolder', 'var')
    StatsResultsFolder = check_folder(ResultsTextOutputFolder);
else
    ResultsTextOutputFolder = StatsResultsFolder;
end
ResultsText = {};
Heading = 'Group differences on REM sleep iota activity';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);

[MetadataUniqueMale, MetadataUniqueFemale] = match_participants(MetadataUnique(~isnan(MetadataUnique.R_PeakAmplitude_Iota), :), strcmp(MetadataUnique.Sex(~isnan(MetadataUnique.R_PeakAmplitude_Iota)), 'm'), false, 2);

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');

AllCycleData = adjust_cycle_data(AllCycleData, Metadata);

if SkipFirstCycle
    CycleKeep = AllCycleData.CycleIdx ~= 1;
else
    CycleKeep = true(height(AllCycleData), 1);
end


DatasetGroups = {'KISPI', 'NIN'};
DatasetLabels = {'Zurich (KISPI)', 'Amsterdam (NIN)'};


%% Age, sex and diagnosis effects on iota peak properties

load(fullfile(CacheDir, 'Transitions.mat'), ...
    'SigmoidsIntoREM', 'MetadataUnique')

BandLabels = fieldnames(Parameters.Bands);
section_header('Group and age effects on peak properties')

PeakMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
PeakMeasureLabels = PeakMeasures;
PeakMeasureKeys = {'Frequency', 'Amplitude', 'Bandwidth'}; % struct keys for stored models
DemoFormulaBase = ' ~ Age + Sex + Group + (1|Participant)';
DatasetGroupCoef = {'Group_ADHD', 'Group_insomnia'}; % match the non-HC group per dataset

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
    DataLabs = Parameters.Datasets.(DatasetGroups{DatasetIdx});
    ModelMetadata = MetadataStat(ismember(MetadataStat.Dataset, DataLabs), :);
    ModelMetadata.Age = ModelMetadata.Age - mean(ModelMetadata.Age, 'omitnan');
    % Make categorical *after* subsetting so unused levels (e.g.,
    % 'insomnia' in the KISPI subset) don't leave empty columns in the
    % design matrix and cause rank deficiency.
    ModelMetadata.Participant = removecats(categorical(ModelMetadata.Participant));
    ModelMetadata.Sex   = removecats(categorical(ModelMetadata.Sex));
    ModelMetadata.Group = removecats(categorical(ModelMetadata.Group));
    GroupCoef = DatasetGroupCoef{DatasetIdx};
    DemoModels.(DatasetGroups{DatasetIdx}) = struct();

    fprintf('\n--- %s (Nr = %d, Np = %d) ---\n', ...
        DatasetLabels{DatasetIdx}, height(ModelMetadata), numel(unique(ModelMetadata.Participant)));

    % (i) Continuous peak measures
    for MeasureIdx = 1:numel(PeakMeasures)
        formula = [PeakMeasures{MeasureIdx}, DemoFormulaBase];
        try
            DemoLME = fitlme(ModelMetadata, formula);
        catch ME
            fprintf('  %s: model failed (%s)\n', PeakMeasures{MeasureIdx}, ME.message);
            continue
        end
        fprintf('\n  %s (%s):\n', PeakMeasureLabels{MeasureIdx}, formula);
        disp(DemoLME) % full model into the txt file
        DemoModels.(DatasetGroups{DatasetIdx}).(PeakMeasureKeys{MeasureIdx}) = DemoLME;
    end

    % (ii) Prevalence: binomial GLMM on HasIota
    formula = ['HasIota', DemoFormulaBase];
    try
        DemoGLME = fitglme(ModelMetadata, formula, 'Distribution', 'Binomial');
    catch ME
        fprintf('  HasIota: model failed (%s)\n', ME.message);
        continue
    end
    fprintf('\n  iota peak prevalence (%s, binomial GLMM):\n', formula);
    disp(DemoGLME) % full model into the txt file
    DemoModels.(DatasetGroups{DatasetIdx}).Prevalence = DemoGLME;
end

%%% Manuscript paragraphs: demographic effects on iota peak measures.
% Wording is assembled directly below so the paragraphs
% can be pasted straight into the article and regenerated whenever the numbers
% change: one paragraph for sex (Zurich then Amsterdam), one for ADHD (Zurich),
% one for insomnia (Amsterdam).
section_header('Demographic effects -- manuscript paragraphs')
DemoParagraphs = demographic_text(DemoModels);
for ParaIdx = 1:numel(DemoParagraphs)
    fprintf('%s\n\n', DemoParagraphs{ParaIdx});
end


% Text for the paper
Subheadings = {'Age effects', 'Sex effects', 'ADHD effects', 'Insomnia effects'};
for ParaIdx = 1:numel(DemoParagraphs)
    ResultsText(end+1, :) = {Heading, Subheadings{ParaIdx}, DemoParagraphs{ParaIdx}};
end


%% Age-matched comparison of male and female iota amplitudes
disp(' ')
disp('____Peak amplitude: male vs female (age-matched, unpaired)_____')

% Match males to females by age (sex ignored in the matcher, so the patient
% group is males and the control group the age-matched females).

AmpMeasures = { ...
    'R_PeakAmplitude_Iota',   'REM iota'};

for MeasureIdx = 1:size(AmpMeasures, 1)
    Col = AmpMeasures{MeasureIdx, 1};
    Label = AmpMeasures{MeasureIdx, 2};
    StageName = extractBefore(Col, '_');
    MaleData = MetadataUniqueMale.(Col)(~isnan(MetadataUniqueMale.([StageName, '_Power_Theta'])));
    FemaleData = MetadataUniqueFemale.(Col)(~isnan(MetadataUniqueFemale.([StageName, '_Power_Theta'])));
    SSex = unpaired_ttest(MaleData, FemaleData, Stats);
    fprintf('\n%s peak amplitude, male vs female:\n', Label);
    fprintf('  male %s pp (Np = %s) vs female %s pp (Np = %s); %s\n', ...
        mean_sd_string(SSex.mean1, SSex.std1), n_string(SSex.N(2)), ...
        mean_sd_string(SSex.mean2, SSex.std2), n_string(SSex.N(1)), ...
        stat_fragment(SSex));
    % Text for the paper
    ResultsText(end+1, :) = {Heading, 'Age-matched sex comparison', ...
        sprintf('(male: %s pp; female: %s pp; %s, N = %s)', ...
        mean_sd_string(SSex.mean1, SSex.std1), mean_sd_string(SSex.mean2, SSex.std2), ...
        stat_fragment(SSex, 'NLabel', ''), n_string(sum(SSex.N)))};
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_2_GroupDifferences_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results4_2_GroupDifferences_results.mat'), ...
    'ResultsText', 'Parameters', 'DemoModels');

function DemoParagraphs = demographic_text(DemoModels)
% Text for the paper: cohort names and manuscript wording stay here.
ReportMeasures = {'Prevalence', 'Frequency', 'Amplitude', 'Bandwidth'};
ReportLongNames = {'the prevalence of iota', 'iota peak frequency', 'iota peak amplitude', 'iota peak bandwidth'};
ReportShortNames = {'prevalence', 'frequency', 'amplitude', 'bandwidth'};
% Paragraph, dataset, coefficient, factor, contrast, mention dataset, dataset name.
ReportSentences = { ...
    1, 'KISPI', 'Age', 'age', '', true, 'the Zurich children''s dataset'; ...
    1, 'NIN', 'Age', 'age', '', true, 'the Amsterdam adult dataset'; ...
    2, 'KISPI', 'Sex_m', 'sex', 'female as reference', true, 'the Zurich children''s dataset'; ...
    2, 'NIN', 'Sex_m', 'sex', 'female as reference', true, 'the Amsterdam adult dataset'; ...
    3, 'KISPI', 'Group_ADHD', 'ADHD', 'ADHD minus controls', false, 'the Zurich children''s dataset'; ...
    4, 'NIN', 'Group_insomnia', 'insomnia', 'insomnia minus controls', false, 'the Amsterdam adult dataset'};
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
                ReportFactor, ' on ', strjoin(ReportParts, ', ')];
        else
            ReportSentence = ['There was a significant effect of ', ReportFactor, ' on ', strjoin(ReportParts, ', ')];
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
                ReportNonSignificantText = [strjoin(ReportParts(1:end-1), ', '), ', or ', ReportParts{end}];
            end
            ReportSentence = [ReportSentence, ', but not ', ReportNonSignificantText];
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
                ' (', strjoin(ReportParts, '; '), ').'];
        else
            ReportSentence = ['The effect of ', ReportFactor, ' was not significant for any measure (', strjoin(ReportParts, '; '), ').'];
        end
    end
    ReportParagraphIdx = ReportSentences{ReportSentenceIdx, 1};
    if isempty(DemoParagraphs{ReportParagraphIdx})
        DemoParagraphs{ReportParagraphIdx} = ReportSentence;
    else
        DemoParagraphs{ReportParagraphIdx} = [DemoParagraphs{ReportParagraphIdx}, ' ', ReportSentence];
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
ReportText = sprintf('%s\n%s', Heading, strjoin(Parts, newline));
section_header(Heading)
fprintf('%s\n', ReportText);
end
