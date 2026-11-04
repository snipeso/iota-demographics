% Heterogeneity in iota topographies

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Optional output-folder override.
if exist('ResultsTextOutputFolder', 'var')
    StatsResultsFolder = check_folder(ResultsTextOutputFolder);
else
    ResultsTextOutputFolder = StatsResultsFolder;
end
ResultsText = {};
Heading = 'Heterogeneity in iota topographies';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);


%% Night-to-night similarity of iota topographies

load(fullfile(CacheDir, 'Topographies.mat'), 'CustomTopographies')

IotaTopographies = squeeze(CustomTopographies(:, :, 5, 5));
IotaNight1 =  squeeze(CustomTopographies(MetadataNight1.RecordingIndex, :, 5, 5));
IotaNight2 =  squeeze(CustomTopographies(MetadataNight2.RecordingIndex, :, 5, 5));

%%% Within- vs between-subject iota topography similarity across the two
%%% recording nights, tested with a permutation test. This adapts the
%%% twin-pair topography analysis in scripts_Twins/Stats_Twins.m, using one
%%% person's two nights in place of a twin pair.
%%%
%%% Setup. For every ordered pair of subjects we take the spatial
%%% (across-channel) Pearson correlation between subject i's night-1 iota
%%% topography and subject j's night-2 topography, giving an N x N matrix.
%%% Its diagonal is the matched, within-subject similarity (same person, two
%%% nights); the off-diagonal entries are between-subject similarities
%%% (one person's night against a different person's night). Correlations are
%%% Fisher z-transformed (atanh) before averaging because r is bounded and
%%% non-normal; means are transformed back to r (tanh) for reporting.
%%%
%%% Test. The statistic is the mean within-subject correlation (the diagonal,
%%% in Fisher-z space). Under the null hypothesis a person's two nights are no
%%% more alike than two different people's nights, so night-2 identity is
%%% exchangeable across subjects. We build the null distribution by randomly
%%% permuting the night-2 subject labels nPerm times and, for each
%%% permutation, taking the mean correlation along the permuted (shuffled)
%%% pairing. The one-sided permutation p-value is the proportion of permuted
%%% means at least as large as the observed within-subject mean, using the
%%% standard (count + 1) / (nPerm + 1) estimator. Each permutation is a
%%% derangement (no subject matched to itself), so the null is purely
%%% between-subject, as is standard in identifiability analyses. We also report a permutation
%%% z-score, z = (observed - mean(null)) / std(null): how many null standard
%%% deviations the observed within-subject similarity sits above chance. The
%%% RNG is seeded so the permutation result is reproducible.

nSubjects = size(IotaNight1, 1);
TopoZ = nan(nSubjects);   % Fisher z-transformed across-channel correlations
for ii = 1:nSubjects
    for jj = 1:nSubjects
        TopoZ(ii, jj) = atanh(corr(IotaNight1(ii, :)', IotaNight2(jj, :)', 'Rows', 'complete'));
    end
end

OnDiag = logical(eye(nSubjects));
WithinZ  = TopoZ(OnDiag);    % same person, night 1 vs night 2 (matched)
BetweenZ = TopoZ(~OnDiag);   % different people, night 1 vs night 2 (randomised)
WithinZ  = WithinZ(isfinite(WithinZ));
BetweenZ = BetweenZ(isfinite(BetweenZ));

ObservedZ = mean(WithinZ);   % test statistic, Fisher-z space

rng(0, 'twister');           % seed so the permutation result is reproducible
nPerm = 10000;
NullMeans = nan(nPerm, 1);
for PermIdx = 1:nPerm
    % derangement: match each night-1 topography to a different person's
    % night-2 (reject any shuffle leaving someone matched to themselves)
    Perm = randperm(nSubjects);
    while any(Perm == 1:nSubjects)
        Perm = randperm(nSubjects);
    end
    PermZ = TopoZ(sub2ind([nSubjects, nSubjects], (1:nSubjects)', Perm'));
    NullMeans(PermIdx) = mean(PermZ(isfinite(PermZ)));
end

pPerm = (sum(NullMeans >= ObservedZ) + 1) / (nPerm + 1);
zPerm = (ObservedZ - mean(NullMeans)) / std(NullMeans);
PermStats = struct('StatID', 'z_perm', 'z', zPerm, 'p', pPerm);

section_header('Topography correlations: within- vs between-subject (two nights, permutation test)')
fprintf('  Within-subject (same person, two nights) iota topography correlation: r = %s (Np = %s).\n', ...
    r_string(tanh(ObservedZ)), n_string(numel(WithinZ)));
fprintf('  Between-subject (randomised pairs) iota topography correlation: r = %s (recording pairs = %s).\n', ...
    r_string(tanh(mean(BetweenZ))), n_string(numel(BetweenZ)));
fprintf('  Within > between (one-sided, %s permutations): %s\n', ...
    n_string(nPerm), stat_fragment(PermStats));


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Spatial similarity across nights', sprintf('an average r of %s (N = %s; using Fisher''s z transformation), exceeding similarity between different individuals (r = %s; %s random re-pairings, %s)', ...
    r_string(tanh(ObservedZ)), n_string(numel(WithinZ)), r_string(tanh(mean(BetweenZ))), n_string(nPerm), stat_fragment(PermStats))};


nExamples = 5;

TypeTitles = {["Frontal"; "Bilateral"],  [ "Frontal"; "Unilateral"], ["Frontal"; "Midline"], ...
    ["Parietal"; "Bilateral"], ["Parietal"; "Unilateral"],  ["Quadripolar"], ["Pentapolar"], ...
    ["Tripolar", "Up point"], ["Tripolar", "Down point"], ["Unclear"]};

load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual', 'ExampleIndexes')
%%% identify the most common topography types (filtered: only recordings
%%% with R iota amplitude above threshold drive type proportions)
[~, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(MetadataManual, 'Sessions');
Types = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
Types(ismember(Types(:, 1), [0 10]), :) = []; % remove 0 (no iota peak) and 10 (undefined peak)
Types(Types(:, 3)< 1, :) = []; % remove rare types
Types = sortrows(Types, 2, 'descend');

 disp(['Max lowest peak of removed types: ', num2str(ceil(Types(nExamples+1, 3))), '%'])

Types = Types(1:nExamples, :);

% remap any non-main, non-zero TopoType to 11 ("Other") so downstream panels
% can treat it as a single category. Applied to the full unique table so
% panel B's bar chart shows every category, including "No peak".
OtherCode = 11;
UnclearTopographyProportion = nnz(MetadataUnique.TopoType == 10)/nnz(MetadataUnique.TopoType ~= 0);
MetadataUnique.TopoType(~ismember(MetadataUnique.TopoType, Types(:,1)) & MetadataUnique.TopoType ~= 0) = OtherCode;
MetadataUniqueMain = MetadataUnique(MetadataUnique.TopoType ~= 0, :);

% Recompute the percentages shown on panel A relative to the full dataset
% (above-threshold filter is only used to select which types are "common").
FullTypes = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
for ExampleIdx = 1:size(Types, 1)
    Match = FullTypes(:, 1) == Types(ExampleIdx, 1);
    Types(ExampleIdx, 2:3) = FullTypes(Match, 2:3);
end

% Shared categories / colors / labels for panels B (all 7), C and D (drop last).
TypeCodes = [Types(:,1); OtherCode; 0];

Titles = [reshape(TypeTitles(Types(:, 1)), 1, []), {"Other"}, {"No peak"}];

ClassLabels = cellfun(@(t) char(strjoin(string(t), ' ')), Titles, 'UniformOutput', false);
%%% (a) Topography proportions -- descriptive
fprintf('Topography type proportions (unique participants with a peak):\n');
for ExampleIdx = 1:size(Types, 1)
    TitleStr = strjoin(string(Titles{ExampleIdx}), ' ');
    fprintf('  %s: %s (Np = %s)\n', TitleStr, ...
        pct_string(Types(ExampleIdx, 3)/100), n_string(Types(ExampleIdx, 2)));
    % Text for the paper
    ResultsText(end+1, :) = {Heading, ['Topography prevalence: ', char(TitleStr)], ...
        pct_string(Types(ExampleIdx, 3)/100)};
end

ResultsText(end+1, :) = {Heading, 'Unclassifiable topographies', ...
    pct_string(UnclearTopographyProportion)};

%%% (b) Age effect on each topography category (logistic regression)
% Compare each main category against all other unique participants,
% including participants with no peak, as in the Figure 5 analysis.
AgeModels = cell(size(Types, 1), 1);
fprintf('\nLogistic regression: P(category) ~ Age, on unique participants:\n');
for ExampleIdx = 1:size(Types, 1)
    Code = Types(ExampleIdx, 1);
    TitleStr = char(strjoin(string(Titles{ExampleIdx}), ' '));
    HasThis = double(MetadataUnique.TopoType == Code);
    MetadataUniqueModel = table(HasThis, MetadataUnique.Age, 'VariableNames', {'IsThis', 'Age'});
    MetadataUniqueModel(~isfinite(MetadataUniqueModel.Age), :) = [];
    if height(MetadataUniqueModel) < 2 || numel(unique(MetadataUniqueModel.IsThis)) < 2
        Fragment = sprintf('%s: insufficient data to estimate the age effect.', TitleStr);
    else
        GLMTopo = fitglm(MetadataUniqueModel, 'IsThis ~ Age', 'Distribution', 'binomial');
        AgeModels{ExampleIdx} = GLMTopo;
        bAge = GLMTopo.Coefficients.Estimate(strcmp(GLMTopo.Coefficients.Row, 'Age'));
        pAge = GLMTopo.Coefficients.pValue(strcmp(GLMTopo.Coefficients.Row, 'Age'));
        Fragment = sprintf('%s: OR per year of age = %s, p %s, Np = %s, Np_cases = %s.', ...
            TitleStr, num_string(exp(bAge), 3), p_relation_string(pAge), ...
            n_string(height(MetadataUniqueModel)), n_string(sum(MetadataUniqueModel.IsThis)));
    end
    fprintf('  %s\n', Fragment);
    ResultsText(end+1, :) = {Heading, 'Age effects on topography prevalence (logistic regression)', Fragment};
end

%%% (c) Pairwise peak property differences across topo categories
% Run unpaired t-tests per pair, apply FDR across all pairs per measure,
% emit fragments only for surviving pairs.
PairCols = {'R_PeakAmplitude_Iota', 'R_PeakFrequency_Iota', 'R_PeakBandwidth_Iota'};
PairLabels = {'amplitude', 'frequency', 'bandwidth'};
TypeCodesMain = TypeCodes(1:end-1); % drop "No peak"
ClassLabelsMain = ClassLabels(1:end-1);
nCatsMain = numel(TypeCodesMain);

fprintf('\nPairwise category differences (unpaired t-tests, FDR-corrected per measure):\n');
for MeasureIdx = 1:numel(PairCols)
    DataCells = cell(1, nCatsMain);
    for CatIdx = 1:nCatsMain
        Rows = MetadataUniqueMain.TopoType == TypeCodesMain(CatIdx);
        DataCells{CatIdx} = MetadataUniqueMain.(PairCols{MeasureIdx})(Rows);
        DataCells{CatIdx} = DataCells{CatIdx}(~isnan(DataCells{CatIdx}));
    end

    PairStats = cell(nCatsMain);
    pVec = [];
    PairIndices = [];
    for ii = 1:nCatsMain-1
        for jj = ii+1:nCatsMain
            PairStats{ii, jj} = unpaired_ttest(DataCells{ii}, DataCells{jj}, Parameters.Stats);
            pVec(end+1, 1) = PairStats{ii, jj}.p; %#ok<SAGROW>
            PairIndices(end+1, :) = [ii, jj]; %#ok<SAGROW>
        end
    end

    [~, ~, ~, pFDR] = fdr_bh(pVec, Parameters.Stats.Alpha, Parameters.Stats.ttest.dep);

    fprintf('\n  Peak %s -- surviving FDR (p < %.2f):\n', ...
        PairLabels{MeasureIdx}, Parameters.Stats.Alpha);
    anyHit = false;
    for idx = 1:numel(pFDR)
        if pFDR(idx) < Parameters.Stats.Alpha
            ii = PairIndices(idx, 1); jj = PairIndices(idx, 2);
            S = PairStats{ii, jj};
            fprintf('    %s vs %s: %s (Np = %s vs %s)\n', ...
                ClassLabelsMain{ii}, ClassLabelsMain{jj}, ...
                stat_fragment(S, 'p', pFDR(idx)), ...
                n_string(S.N(2)), n_string(S.N(1)));
            % Text for the paper
            ResultsText(end+1, :) = {Heading, 'Peak-property comparisons by topography (FDR per measure)', ...
                sprintf('Peak %s, %s minus %s: %s (Np = %s vs %s).', ...
                PairLabels{MeasureIdx}, ClassLabelsMain{jj}, ClassLabelsMain{ii}, stat_fragment(S, 'p', pFDR(idx)), ...
                n_string(S.N(1)), n_string(S.N(2)))};
            anyHit = true;
        end
    end
    if ~anyHit; fprintf('    (none)\n'); end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Across-session consistency of topography categories
% Use the original manual categories in the paired-night tables, before
% uncommon categories are pooled into "Other" in MetadataUnique.
BootTopo = [];
Valid = isfinite(MetadataNight1.TopoType) & isfinite(MetadataNight2.TopoType) & ...
    MetadataNight1.TopoType ~= 0 & MetadataNight2.TopoType ~= 0;
if ~any(Valid)
    Fragment = 'No valid paired-session topography categories; category consistency was not estimated.';
else
    rng(0, 'twister');
    BootTopo = bootstrap_within_diff(MetadataNight1.TopoType(Valid), MetadataNight2.TopoType(Valid), 0);
    Fragment = sprintf(['The same topography category was assigned across nights in %s of participants, ' ...
        'versus %s expected by chance (95%% permutation interval %s; ' ...
        'one-sided permutation p %s; Np = %s; %s permutations).'], ...
        pct_string(BootTopo.obsProp), pct_string(BootTopo.chanceLevel), ...
        ci_string(BootTopo.ci95), p_relation_string(BootTopo.p_ge), ...
        n_string(BootTopo.n), n_string(BootTopo.nPerm));
end
fprintf('\nAcross-session topography consistency (exact category match):\n  %s\n', Fragment);
ResultsText(end+1, :) = {Heading, 'Topography category consistency across nights', Fragment};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results5_TopographyVariants_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results5_TopographyVariants_results.mat'), ...
    'ResultsText', 'Parameters', 'PermStats', 'AgeModels', 'BootTopo', 'Types', 'Titles');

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
