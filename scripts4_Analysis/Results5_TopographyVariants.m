% Heterogeneity in iota topographies

%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Heterogeneity in iota topographies';


%% Heterogeneity in iota topographies

ResultsText = {};
section_header(Heading)

% Night-to-night similarity of iota topographies
load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, ~, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');



load(fullfile(CacheDir, 'Topographies.mat'), 'CustomTopographies')

IotaNight1 =  squeeze(CustomTopographies(MetadataNight1.RecordingIndex, :, 5, 5));
IotaNight2 =  squeeze(CustomTopographies(MetadataNight2.RecordingIndex, :, 5, 5));

% Within- vs between-subject iota topography similarity across the two
% recording nights, tested with a permutation test. This adapts the
% twin-pair topography analysis in scripts_Twins/Stats_Twins.m, using one
% person's two nights in place of a twin pair.
%
% Setup. For every ordered pair of subjects we take the spatial
% (across-channel) Pearson correlation between subject i's night-1 iota
% topography and subject j's night-2 topography, giving an N x N matrix.
% Its diagonal is the matched, within-subject similarity (same person, two
% nights); the off-diagonal entries are between-subject similarities
% (one person's night against a different person's night). Correlations are
% Fisher z-transformed (atanh) before averaging because r is bounded and
% non-normal; means are transformed back to r (tanh) for reporting.
%
% Test. The statistic is the mean within-subject correlation (the diagonal,
% in Fisher-z space). Under the null hypothesis a person's two nights are no
% more alike than two different people's nights, so night-2 identity is
% exchangeable across subjects. We build the null distribution by randomly
% permuting the night-2 subject labels nPerm times and, for each
% permutation, taking the mean correlation along the permuted (shuffled)
% pairing. The one-sided permutation p-value is the proportion of permuted
% means at least as large as the observed within-subject mean, using the
% standard (count + 1) / (nPerm + 1) estimator. Each permutation is a
% derangement (no subject matched to itself), so the null is purely
% between-subject, as is standard in identifiability analyses. We also report a permutation
% z-score, z = (observed - mean(null)) / std(null): how many null standard
% deviations the observed within-subject similarity sits above chance. The
% RNG is seeded so the permutation result is reproducible.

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

nExamples = 5;

TypeTitles = {["Frontal"; "Bilateral"],  [ "Frontal"; "Unilateral"], ["Frontal"; "Midline"], ...
    ["Parietal"; "Bilateral"], ["Parietal"; "Unilateral"],  ["Quadripolar"], ["Pentapolar"], ...
    ["Tripolar", "Up point"], ["Tripolar", "Down point"], ["Unclear"]};

load(fullfile(CacheDir, 'GuiCache.mat'), 'MetadataManual', 'ExampleIndexes')
% identify the most common topography types (filtered: only recordings
% with R iota amplitude above threshold drive type proportions)
[~, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(MetadataManual, 'Sessions');
Types = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
Types(ismember(Types(:, 1), [0 10]), :) = []; % remove 0 (no iota peak) and 10 (undefined peak)
Types(Types(:, 3)< 1, :) = []; % remove rare types
Types = sortrows(Types, 2, 'descend');


Types = Types(1:nExamples, :);

% remap any non-main, non-zero TopoType to 11 ("Other") so downstream panels
% can treat it as a single category. Applied to the full unique table so
% panel B's bar chart shows every category, including "No peak".
OtherCode = 11;
UnclearTopographyProportion = nnz(MetadataUnique.TopoType == 10)/nnz(MetadataUnique.TopoType ~= 0);
MetadataUnique.TopoType(~ismember(MetadataUnique.TopoType, Types(:,1)) & MetadataUnique.TopoType ~= 0) = OtherCode;

% Recompute the percentages shown on panel A relative to the full dataset
% (above-threshold filter is only used to select which types are "common").
FullTypes = tabulate(MetadataUnique.TopoType(MetadataUnique.TopoType~=0));
for ExampleIdx = 1:size(Types, 1)
    Types(ExampleIdx, 2:3) = FullTypes(FullTypes(:, 1) == Types(ExampleIdx, 1), 2:3);
end

Titles = [reshape(TypeTitles(Types(:, 1)), 1, []), {"Other"}, {"No peak"}];

% Topography proportions reported in the manuscript.
[~, DraftOrder] = ismember(Types(:, 1), [1 2 3 6 4]);
DraftOrder(DraftOrder == 0) = inf;
[~, ReportOrder] = sort(DraftOrder);
for ExampleIdx = ReportOrder'
    TitleStr = strjoin(string(Titles{ExampleIdx}), ' ');
    ResultsText(end+1, :) = {Heading, ['Topography prevalence: ', char(TitleStr)], ...
        pct_string(Types(ExampleIdx, 3)/100)};
end

ResultsText(end+1, :) = {Heading, 'Unclassifiable topographies', ...
    pct_string(UnclearTopographyProportion)};

ResultsText(end+1, :) = {Heading, 'Across-night spatial similarity within participants', ...
    sprintf('r = %s\nN = %s participant pairs', r_string(tanh(ObservedZ)), n_string(numel(WithinZ)))};
ResultsText(end+1, :) = {Heading, 'Across-night spatial similarity between participants', ...
    sprintf('(r = %s; %s random re-pairings, %s)', r_string(tanh(mean(BetweenZ))), ...
    regexprep(n_string(nPerm), '(\d)(?=(\d{3})+$)', '$1,'), stat_fragment(PermStats))};

% Compare each main category against all other unique participants,
% including participants with no peak, as in the Figure 5 analysis.
for ExampleIdx = 1:size(Types, 1)
    HasThis = double(MetadataUnique.TopoType == Types(ExampleIdx, 1));
    MetadataUniqueModel = table(HasThis, MetadataUnique.Age, 'VariableNames', {'IsThis', 'Age'});
    MetadataUniqueModel(~isfinite(MetadataUniqueModel.Age), :) = [];
    if height(MetadataUniqueModel) >= 2 && numel(unique(MetadataUniqueModel.IsThis)) >= 2
        AgeModel = fitglm(MetadataUniqueModel, 'IsThis ~ Age', 'Distribution', 'binomial');
        TypeName = regexprep(strjoin(string(Titles{ExampleIdx}), '_'), '\s+', '_');
        ModelFilename = sprintf('Results5_TopographyVariants_Age_%s_model.txt', TypeName);
        save_model(AgeModel, fullfile(StatsResultsFolder, ModelFilename));
    end
end

% Save exact-category agreement separately from spatial similarity.
% Use the original manual categories in the paired-night tables, before
% uncommon categories are pooled into "Other" in MetadataUnique.
Valid = isfinite(MetadataNight1.TopoType) & isfinite(MetadataNight2.TopoType) & ...
    MetadataNight1.TopoType ~= 0 & MetadataNight2.TopoType ~= 0;
if any(Valid)
    rng(0, 'twister');
    BootTopo = bootstrap_within_diff(MetadataNight1.TopoType(Valid), MetadataNight2.TopoType(Valid), 0);
    ResultsText(end+1, :) = {Heading, 'Across-night exact topography category agreement', ...
        sprintf('%s exact matches vs %s by chance (95%% null interval %s), p %s, N = %s participant pairs', ...
        pct_string(BootTopo.obsProp), pct_string(BootTopo.chanceLevel), ci_string(BootTopo.ci95), ...
        p_relation_string(BootTopo.p_ge), n_string(BootTopo.n))};
end


ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results5_TopographyVariants.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);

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
