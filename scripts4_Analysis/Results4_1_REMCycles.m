% REM cycle analysis

%% Parameters and cycle data

Parameters = analysisParameters();
Paths = Parameters.Paths;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
DatasetLabels = Parameters.Labels.DatasetLabels;
SkipFirstCycle = false; % true excludes cycle 1 from cycle-power models and correlations

StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'REM cycle analysis';

load(fullfile(Paths.Cache, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
Metadata = adjust_metadata(Metadata);

AllCycleData = adjust_cycle_data(AllCycleData, Metadata);


%% REM cycle analysis

ResultsText = {};
section_header(Heading)

if SkipFirstCycle
    CycleKeep = AllCycleData.CycleIdx ~= 1;
else
    CycleKeep = true(height(AllCycleData), 1);
end


section_header('REM quality effect on cycle band power')
% Prespecified iota model with participant and recording random intercepts.

CycleBands = {'Iota'};

FixedEffects = 'Lab + Age + Bandwidth + CycleIdx + REMDur + CycleIdx:Bandwidth + REMDur:Bandwidth';
RandomEffects = '(1|Participant) + (1|Participant:RecordingIndex)';


CyclePowerModels = struct(); % store fitted models for the manuscript paragraph

% Preserve the original pooled scaling reference for cycle number and REM
% duration so removing the unused beta model does not change the iota fit.
CycleScaleKeep = CycleKeep & isfinite(AllCycleData.R_PeakBandwidth_Iota) & ...
    isfinite(AllCycleData.CycleIdx) & isfinite(AllCycleData.REMDur) & ...
    (isfinite(AllCycleData.CustomPower_Beta) | isfinite(AllCycleData.CustomPower_Iota));
CycleScalePredictors = {'CycleIdx', 'REMDur'};
CyclePredictorMeans = zeros(1, numel(CycleScalePredictors));
CyclePredictorSDs = zeros(1, numel(CycleScalePredictors));
for PredictorIdx = 1:numel(CycleScalePredictors)
    PredictorName = CycleScalePredictors{PredictorIdx};
    PredictorValues = AllCycleData.(PredictorName)(CycleScaleKeep);
    CyclePredictorMeans(PredictorIdx) = mean(PredictorValues);
    CyclePredictorSDs(PredictorIdx) = std(PredictorValues);
    assert(isfinite(CyclePredictorSDs(PredictorIdx)) && CyclePredictorSDs(PredictorIdx) > 0, ...
        'Cannot standardize %s: insufficient data or zero variation.', PredictorName);
end
for BandIdx = 1:numel(CycleBands)
    Band = CycleBands{BandIdx};
    PowerCol = ['CustomPower_', Band];

    % combined table: valid power, optional first-cycle exclusion,
    % and a defined iota bandwidth (needed for the narrow/broad split)
    Keep = isfinite(AllCycleData.(PowerCol)) & CycleKeep & ...
        isfinite(AllCycleData.R_PeakBandwidth_Iota);
    Tbl = AllCycleData(Keep, :);

    % categorical predictors
    Tbl.Participant    = categorical(Tbl.Participant);
    Tbl.RecordingIndex = categorical(Tbl.RecordingIndex);
    Tbl.Lab            = removecats(categorical(Tbl.Lab));
    Labs = categories(Tbl.Lab);
    for LabIdx = 1:numel(Labs)
        Lab = Labs{LabIdx};
        if isfield(DatasetLabels, Lab)
            Tbl.Lab = renamecats(Tbl.Lab, string(Lab), DatasetLabels.(Lab));
        end
    end
    BandwidthClass     = repmat("broad", height(Tbl), 1);
    BandwidthClass(Tbl.R_PeakBandwidth_Iota < SplitBandwidthValue) = "narrow";
    Tbl.Bandwidth      = categorical(BandwidthClass, {'narrow', 'broad'});
    Tbl.Age            = Tbl.Age - mean(Tbl.Age, 'omitnan'); % centre age
    for PredictorIdx = 1:numel(CycleScalePredictors)
        PredictorName = CycleScalePredictors{PredictorIdx};
        Tbl.(PredictorName) = (Tbl.(PredictorName) - CyclePredictorMeans(PredictorIdx)) ...
            ./ CyclePredictorSDs(PredictorIdx);
    end

    % Fit the prespecified model once, retaining both bandwidth interactions.
    CycleFormula = [PowerCol, ' ~ ', FixedEffects, ' + ', RandomEffects];
    CycleModel = fitlme(Tbl, CycleFormula, 'FitMethod', 'REML');

    CyclePowerModels.(Band) = CycleModel; % for the manuscript paragraph
end

save_model(struct2cell(CyclePowerModels), fullfile(StatsResultsFolder, 'Results4_1_REMCycles_models.txt'), ...
    fieldnames(CyclePowerModels));

% Manuscript paragraph: bandwidth / sleep-cycle / REM-duration effects on
% iota cycle power. Wording is assembled directly below
% from the prespecified Iota model so it can be pasted straight into the
% article and regenerated whenever the numbers change.
CyclePowerParagraph = cycle_power_text(CyclePowerModels);


ResultsText(end+1, :) = {Heading, 'Linear mixed effects model of iota during sleep cycles', CyclePowerParagraph};

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_1_REMCycles.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);

function CyclePowerParagraph = cycle_power_text(CyclePowerModels)
% Project-specific wording stays in this script.
ReportModel = CyclePowerModels.Iota;
ReportMainTerms = { ...
    'Bandwidth_broad', 'bandwidth', 'broad referenced to narrow'; ...
    'CycleIdx', 'sleep cycle', ''; ...
    'REMDur', 'REM duration', ''};
ReportInteractionTerms = { ...
    'CycleIdx:Bandwidth_broad', 'sleep cycle'; ...
    'REMDur:Bandwidth_broad', 'REM duration'};
ReportMainItems = cell(1, size(ReportMainTerms, 1));
ReportMainSignificant = false(size(ReportMainItems));
for ReportTermIdx = 1:numel(ReportMainItems)
    ReportRow = strcmp(ReportModel.Coefficients.Name, ReportMainTerms{ReportTermIdx, 1});
    ReportStat = strrep(lme_term_fragment(ReportModel, ReportMainTerms{ReportTermIdx, 1}), 'beta = ', [char(946), ' = ']);
    if ~isempty(ReportMainTerms{ReportTermIdx, 3})
        ReportStat = [ReportMainTerms{ReportTermIdx, 3}, ': ', ReportStat];
    end
    ReportMainItems{ReportTermIdx} = [ReportMainTerms{ReportTermIdx, 2}, ' (', ReportStat, ')'];
    ReportMainSignificant(ReportTermIdx) = any(ReportRow) && ReportModel.Coefficients.pValue(ReportRow) < 0.05;
end
ReportInteractionItems = cell(1, size(ReportInteractionTerms, 1));
ReportInteractionSignificant = false(size(ReportInteractionItems));
ReportInteractionSigns = cell(size(ReportInteractionItems));
for ReportTermIdx = 1:numel(ReportInteractionItems)
    ReportRow = strcmp(ReportModel.Coefficients.Name, ReportInteractionTerms{ReportTermIdx, 1});
    if any(ReportRow)
        ReportInteractionSignificant(ReportTermIdx) = ReportModel.Coefficients.pValue(ReportRow) < 0.05;
        if ReportModel.Coefficients.Estimate(ReportRow) < 0
            ReportInteractionSigns{ReportTermIdx} = 'negative';
        else
            ReportInteractionSigns{ReportTermIdx} = 'positive';
        end
        ReportInteractionItems{ReportTermIdx} = [ReportInteractionTerms{ReportTermIdx, 2}, ...
            ' (', strrep(lme_term_fragment(ReportModel, ReportInteractionTerms{ReportTermIdx, 1}), 'beta = ', [char(946), ' = ']), ')'];
    else
        ReportInteractionItems{ReportTermIdx} = [ReportInteractionTerms{ReportTermIdx, 2}, ' (not retained)'];
    end
end
% Join the term lists for the paragraph.
ReportGroups = {ReportMainItems(ReportMainSignificant), ReportMainItems(~ReportMainSignificant), ...
    ReportInteractionItems(ReportInteractionSignificant), ReportInteractionItems(~ReportInteractionSignificant)};
ReportJoined = cell(1, numel(ReportGroups));
for ReportGroupIdx = 1:numel(ReportGroups)
    ReportParts = ReportGroups{ReportGroupIdx};
    if isempty(ReportParts)
        ReportJoined{ReportGroupIdx} = '';
    elseif numel(ReportParts) == 1
        ReportJoined{ReportGroupIdx} = ReportParts{1};
    else
        ReportJoined{ReportGroupIdx} = [strjoin(ReportParts(1:end-1), [',', newline]), ...
            newline, 'and ', ReportParts{end}];
    end
end
if any(ReportMainSignificant)
    ReportMainClause = ['We found significant main effects of', newline, ReportJoined{1}];
    if any(~ReportMainSignificant)
        ReportMainClause = [ReportMainClause, ',', newline, 'but no significant effect of', newline, ReportJoined{2}];
    end
else
    ReportMainClause = ['We found no significant main effects of', newline, ReportJoined{2}];
end
if ~any(ReportInteractionSignificant)
    ReportInteractionClause = ['.', newline, 'There was no significant interaction with bandwidth for', ...
        newline, ReportJoined{4}, '.'];
else
    ReportSigns = ReportInteractionSigns(ReportInteractionSignificant);
    if all(strcmp(ReportSigns, ReportSigns{1}))
        ReportInteractionText = ReportJoined{3};
        if nnz(ReportInteractionSignificant) == 2
            ReportInteractionText = ['both ', ReportInteractionText];
        end
        ReportInteractionClause = [',', newline, 'as well as a significant ', ReportSigns{1}, ...
            ' interaction with bandwidth for', newline, ReportInteractionText];
    else
        ReportSignificantIndices = find(ReportInteractionSignificant);
        ReportParts = cell(1, numel(ReportSignificantIndices));
        for ReportPartIdx = 1:numel(ReportSignificantIndices)
            ReportTermIdx = ReportSignificantIndices(ReportPartIdx);
            if ReportPartIdx == 1
                ReportParts{ReportPartIdx} = ['a significant ', ReportInteractionSigns{ReportTermIdx}, ...
                    ' interaction with bandwidth for', newline, ReportInteractionItems{ReportTermIdx}];
            else
                ReportParts{ReportPartIdx} = ['a significant ', ReportInteractionSigns{ReportTermIdx}, ...
                    ' interaction for', newline, ReportInteractionItems{ReportTermIdx}];
            end
        end
        ReportInteractionClause = [',', newline, 'as well as ', strjoin(ReportParts, [newline, 'and '])];
    end
    if any(~ReportInteractionSignificant)
        ReportInteractionClause = [ReportInteractionClause, ',', newline, ...
            'but no significant interaction with bandwidth for', newline, ReportJoined{4}];
    end
    ReportInteractionClause = [ReportInteractionClause, '.'];
end
CyclePowerParagraph = [ReportMainClause, ReportInteractionClause];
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
