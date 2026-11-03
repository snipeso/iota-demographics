% REM cycle analysis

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
Heading = 'REM cycle analysis';
section_header(Heading)

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'Metadata', 'AllCycleData')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');

AllCycleData = adjust_cycle_data(AllCycleData, Metadata);

if SkipFirstCycle
    CycleKeep = AllCycleData.CycleIdx ~= 1;
else
    CycleKeep = true(height(AllCycleData), 1);
end


%% Linear mixed effects model of iota power during sleep cycles
% Prespecified iota model with participant and recording random intercepts.
section_header('REM quality effect on cycle band power')

CycleBands = {'Iota'};
SplitBandwidthValue = Parameters.SplitBandwidthValue;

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
CycleScalingNote = sprintf(['Cycle number and REM duration were z-scored using the same pooled cycle-level means and SDs for both bands ' ...
    '(cycle number: mean %.3g, SD %.3g; REM duration: mean %.3g min, SD %.3g min). ' ...
    'Power remains in periodic-power units; predictor coefficients are per 1 SD. ' ...
    'The bandwidth contrast is broad minus narrow at average cycle number and REM duration.'], ...
    CyclePredictorMeans(1), CyclePredictorSDs(1), CyclePredictorMeans(2), CyclePredictorSDs(2));
fprintf('%s\n', CycleScalingNote);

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

    % full model into the txt file
    fprintf('\n--- %s power, combined (cycles = %d, Np = %d) ---\n', ...
        Band, height(Tbl), numel(unique(Tbl.Participant)));
    fprintf('Prespecified model: %s\n', CycleFormula);
    disp(CycleModel) % full model saved into the txt file
    CyclePowerModels.(Band) = CycleModel; % for the manuscript paragraph


end

%%% Manuscript paragraph: bandwidth / sleep-cycle / REM-duration effects on
% iota cycle power. Wording is assembled directly below
% from the prespecified Iota model so it can be pasted straight into the
% article and regenerated whenever the numbers change.
section_header('Iota cycle power -- manuscript paragraph')
CyclePowerParagraph = cycle_power_text(CyclePowerModels);
fprintf('%s\n\n', CyclePowerParagraph);


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Linear mixed effects model of iota during sleep cycles', [char(CyclePowerModels.Iota.Formula), '. ', CycleScalingNote, ' ', CyclePowerParagraph]};

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_1_REMCycles_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results4_1_REMCycles_results.mat'), ...
    'ResultsText', 'Parameters', 'CyclePowerModels');

function CyclePowerParagraph = cycle_power_text(CyclePowerModels)
% Text for the paper: project-specific wording stays in this script.
ReportModel = CyclePowerModels.Iota;
ReportMainTerms = { ...
    'Bandwidth_broad', 'bandwidth', 'broad vs narrow'; ...
    'CycleIdx', 'sleep cycle', ''; ...
    'REMDur', 'REM duration', ''};
ReportInteractionTerms = { ...
    'CycleIdx:Bandwidth_broad', 'sleep cycle'; ...
    'REMDur:Bandwidth_broad', 'REM duration'};
ReportMainItems = cell(1, size(ReportMainTerms, 1));
ReportMainSignificant = false(size(ReportMainItems));
for ReportTermIdx = 1:numel(ReportMainItems)
    ReportRow = strcmp(ReportModel.Coefficients.Name, ReportMainTerms{ReportTermIdx, 1});
    ReportStat = lme_term_fragment(ReportModel, ReportMainTerms{ReportTermIdx, 1});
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
            ' (', lme_term_fragment(ReportModel, ReportInteractionTerms{ReportTermIdx, 1}), ')'];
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
        ReportJoined{ReportGroupIdx} = [strjoin(ReportParts(1:end-1), ', '), ' and ', ReportParts{end}];
    end
end
if any(ReportMainSignificant)
    ReportMainClause = ['We found significant main effects of ', ReportJoined{1}];
    if any(~ReportMainSignificant)
        ReportMainClause = [ReportMainClause, ', but no significant effect of ', ReportJoined{2}];
    end
else
    ReportMainClause = ['We found no significant main effects of ', ReportJoined{2}];
end
if ~any(ReportInteractionSignificant)
    ReportInteractionClause = ['. There was no significant interaction with bandwidth for ', ReportJoined{4}, '.'];
else
    ReportSigns = ReportInteractionSigns(ReportInteractionSignificant);
    if all(strcmp(ReportSigns, ReportSigns{1}))
        ReportInteractionText = ReportJoined{3};
        if nnz(ReportInteractionSignificant) == 2
            ReportInteractionText = ['both ', ReportInteractionText];
        end
        ReportInteractionClause = [', as well as a significant ', ReportSigns{1}, ...
            ' interaction with bandwidth for ', ReportInteractionText];
    else
        ReportSignificantIndices = find(ReportInteractionSignificant);
        ReportParts = cell(1, numel(ReportSignificantIndices));
        for ReportPartIdx = 1:numel(ReportSignificantIndices)
            ReportTermIdx = ReportSignificantIndices(ReportPartIdx);
            if ReportPartIdx == 1
                ReportParts{ReportPartIdx} = ['a significant ', ReportInteractionSigns{ReportTermIdx}, ...
                    ' interaction with bandwidth for ', ReportInteractionItems{ReportTermIdx}];
            else
                ReportParts{ReportPartIdx} = ['a significant ', ReportInteractionSigns{ReportTermIdx}, ...
                    ' interaction for ', ReportInteractionItems{ReportTermIdx}];
            end
        end
        ReportInteractionClause = [', as well as ', strjoin(ReportParts, ' and ')];
    end
    if any(~ReportInteractionSignificant)
        ReportInteractionClause = [ReportInteractionClause, ...
            '; no significant interaction with bandwidth emerged for ', ReportJoined{4}];
    end
    ReportInteractionClause = [ReportInteractionClause, '.'];
end
CyclePowerParagraph = ['Cycle number and REM duration were z-scored; their coefficients express changes in periodic power per one standard deviation. ', ...
    ReportMainClause, ReportInteractionClause];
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
