% Iota in twin children

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

Parameters = twinParameters();
Alpha = Parameters.Stats.Alpha;
CacheFolder = Parameters.Paths.Cache;
ResultsFolder = check_folder(fullfile(Parameters.Paths.Results, 'Stats'));
if exist('ResultsTextTwinOutputFolder', 'var')
    ResultsFolder = check_folder(ResultsTextTwinOutputFolder);
end


% Preserve the full statistical appendix previously written by StatsNew.
StatisticsFile = fullfile(ResultsFolder, 'Results6_Twins_statistics.txt');
LogFile = fopen(StatisticsFile, 'w', 'n', 'UTF-8');
if LogFile < 0; error('Results6_Twins:CannotOpenLog', 'Cannot write %s.', StatisticsFile); end
fclose(LogFile);
diary(StatisticsFile)
print_analysis_specification(Alpha)

load(fullfile(CacheFolder, 'TwinData.mat'), ...
    'MetadataStruct', 'PeriodicTopographies', 'BandLabels', 'ScoringIndexes')

MZRows = MetadataStruct.Twin1.Zygosity == 1;
DZRows = MetadataStruct.Twin1.Zygosity == 2;

PeakFrequency = [MetadataStruct.Twin1.R_PeakFrequency_Iota, ...
    MetadataStruct.Twin2.R_PeakFrequency_Iota];
HasIotaPeak = isfinite(PeakFrequency);

MeasureFields = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', ...
    'R_PeakBandwidth_Iota'};
MeasureNames = {'peak frequency', 'peak amplitude', 'peak bandwidth'};
MeasureUnits = {'Hz', 'pp', 'Hz'};
MeasureRules = { ...
    'Only pairs in which both twins had a detected iota peak were included.', ...
    ['Amplitude was set to 0 when REM data were available but no iota peak ' ...
    'was detected; unavailable REM data remained missing.'], ...
    'Only pairs in which both twins had a detected iota peak were included.'};

section_header('Iota in twin children')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Peak variables: ICC and structural ACE models

section_header('REM iota peak variables')

PeakResults = struct();

for MeasureIdx = 1:numel(MeasureFields)
    MeasureField = MeasureFields{MeasureIdx};
    PeakData = [MetadataStruct.Twin1.(MeasureField), ...
        MetadataStruct.Twin2.(MeasureField)];

    if strcmp(MeasureField, 'R_PeakAmplitude_Iota')
        HasREMData = [isfinite(MetadataStruct.Twin1.R_PeriodicPower_Iota), ...
            isfinite(MetadataStruct.Twin2.R_PeriodicPower_Iota)];
        PeakData(HasREMData & ~isfinite(PeakFrequency)) = 0;
        PeakData(~HasREMData) = NaN;
    else
        BothTwinsHavePeak = all(isfinite(PeakFrequency), 2);
        PeakData(~BothTwinsHavePeak, :) = NaN;
    end

    MZData = PeakData(MZRows, :);
    DZData = PeakData(DZRows, :);
    MZICC = calculate_twin_icc(MZData, Alpha);
    DZICC = calculate_twin_icc(DZData, Alpha);
    ACE = fit_twin_ace(MZData, DZData);

    PeakResults(MeasureIdx).Name = MeasureNames{MeasureIdx};
    PeakResults(MeasureIdx).DataRule = MeasureRules{MeasureIdx};
    PeakResults(MeasureIdx).MZData = MZData;
    PeakResults(MeasureIdx).DZData = DZData;
    PeakResults(MeasureIdx).MZICC = MZICC;
    PeakResults(MeasureIdx).DZICC = DZICC;
    PeakResults(MeasureIdx).ACE = ACE;

    fprintf('\n--- %s ---\n', MeasureNames{MeasureIdx})
    fprintf('Data rule: %s\n', MeasureRules{MeasureIdx})
    print_icc('MZ', MZICC)
    print_icc('DZ', DZICC)
    print_ace(ACE, MZData, DZData, MeasureUnits{MeasureIdx})
end

TwinSummary = struct( ...
    'nIotaPeaks', nnz(HasIotaPeak), ...
    'nIndividuals', numel(HasIotaPeak), ...
    'MZFrequency', calculate_pair_correlation(PeakFrequency(MZRows, :)), ...
    'DZFrequency', calculate_pair_correlation(PeakFrequency(DZRows, :)));

fprintf('\nPeak presence and Figure 6B correlations:\n')
fprintf('  Iota peaks detected: %s/%s individuals (%s).\n', ...
    n_string(TwinSummary.nIotaPeaks), n_string(TwinSummary.nIndividuals), ...
    pct_string(TwinSummary.nIotaPeaks / TwinSummary.nIndividuals))
fprintf('  MZ peak-frequency Pearson correlation: r = %s, p %s, pairs = %s.\n', ...
    r_string(TwinSummary.MZFrequency.R), ...
    p_relation_string(TwinSummary.MZFrequency.p), ...
    n_string(TwinSummary.MZFrequency.N))
fprintf('  DZ peak-frequency Pearson correlation: r = %s, p %s, pairs = %s.\n', ...
    r_string(TwinSummary.DZFrequency.R), ...
    p_relation_string(TwinSummary.DZFrequency.p), ...
    n_string(TwinSummary.DZFrequency.N))

for MeasureIdx = 1:numel(PeakResults)
    BestModel = PeakResults(MeasureIdx).ACE.BestModel;
    PeakResults(MeasureIdx).SupportsHeritability = ismember(BestModel, {'ACE', 'AE'});

    fprintf('%s decision: lowest-AIC model = %s; model retains A = %s.\n', ...
        PeakResults(MeasureIdx).Name, BestModel, ...
        yes_no(PeakResults(MeasureIdx).SupportsHeritability));
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure 6: pair prevalence and within-pair Pearson correlations
% These use the raw plotted values. ICC/SEM amplitude zero-filling above
% is a separate data rule and does not change the figure correlations.
FigureStatisticsText = evalc('print_figure_statistics(MetadataStruct, MeasureFields, MeasureNames, Alpha)');
fprintf('%s', FigureStatisticsText)

%%% Topography: Markovic spatial correlations and Falconer's estimate

section_header('REM iota topography')

REMStageIdx = find(ScoringIndexes == 1, 1);
IotaBandIdx = find(strcmp(BandLabels, 'Iota'), 1);
Topographies = squeeze(PeriodicTopographies(:, :, :, REMStageIdx, IotaBandIdx));
nTwinPairs = size(Topographies, 1);
nChannels = size(Topographies, 3);

TwinR = nan(nTwinPairs, 1);
for TwinPairIdx = 1:nTwinPairs
    if ~all(HasIotaPeak(TwinPairIdx, :)); continue; end
    Twin1Topography = squeeze(Topographies(TwinPairIdx, 1, :));
    Twin2Topography = squeeze(Topographies(TwinPairIdx, 2, :));
    TwinR(TwinPairIdx) = corr(Twin1Topography, Twin2Topography, 'Rows', 'complete');
end

MZR = TwinR(MZRows & isfinite(TwinR));
DZR = TwinR(DZRows & isfinite(TwinR));

% Make the non-related group as in Markovic et al. (2018): all possible
% pairs of unique participants, excluding the listed sibling pairs.
ParticipantIDs = [string(MetadataStruct.Twin1.ID); string(MetadataStruct.Twin2.ID)];
ParticipantTopographies = [squeeze(Topographies(:, 1, :)); ...
    squeeze(Topographies(:, 2, :))];
ParticipantHasPeak = [HasIotaPeak(:, 1); HasIotaPeak(:, 2)];
ParticipantIDs = ParticipantIDs(ParticipantHasPeak);
ParticipantTopographies = ParticipantTopographies(ParticipantHasPeak, :);
[ParticipantIDs, UniqueParticipantRows] = unique(ParticipantIDs, 'stable');
ParticipantTopographies = ParticipantTopographies(UniqueParticipantRows, :);
nParticipants = numel(ParticipantIDs);

Related = eye(nParticipants) == 1;
for TwinPairIdx = 1:nTwinPairs
    Twin1Idx = find(ParticipantIDs == string(MetadataStruct.Twin1.ID(TwinPairIdx)), 1);
    Twin2Idx = find(ParticipantIDs == string(MetadataStruct.Twin2.ID(TwinPairIdx)), 1);
    if ~isempty(Twin1Idx) && ~isempty(Twin2Idx)
        Related(Twin1Idx, Twin2Idx) = true;
        Related(Twin2Idx, Twin1Idx) = true;
    end
end

AllParticipantR = corr(ParticipantTopographies', 'Rows', 'pairwise');
UnrelatedR = AllParticipantR(triu(~Related, 1));
UnrelatedR = UnrelatedR(isfinite(UnrelatedR));

MZZ = fisher_z(MZR);
DZZ = fisher_z(DZR);
rMZ = mean(MZR);
rDZ = mean(DZR);
rUnrelated = mean(UnrelatedR);
sdMZ = std(MZR);
sdDZ = std(DZR);
sdUnrelated = std(UnrelatedR);

[~, pMZDZ, ~, MZDZStats] = ttest2(MZZ, DZZ, 'Vartype', 'unequal');

[~, TopographyACE] = falconer_fragment(rMZ, rDZ);
h2 = TopographyACE(1);
c2 = TopographyACE(2);
SupportsTopographicHeritability = rMZ > rDZ && pMZDZ < Alpha;

fprintf(['Topographies used each participant''s custom iota band. Correlations ' ...
    'were calculated across %s channels using available channel pairs, and ' ...
    'only peak-positive participants were included.\n'], n_string(nChannels))
fprintf(['MZ: mean r = %s +- %s, pairs = %s; ' ...
    'DZ: mean r = %s +- %s, pairs = %s; ' ...
    'unrelated: mean r = %s +- %s, pairs = %s.\n'], ...
    r_string(rMZ), r_string(sdMZ), n_string(numel(MZR)), ...
    r_string(rDZ), r_string(sdDZ), n_string(numel(DZR)), ...
    r_string(rUnrelated), r_string(sdUnrelated), n_string(numel(UnrelatedR)))
fprintf('MZ vs DZ Welch test on Fisher-z values: t(%s) = %s, p %s.\n', ...
    num_string(MZDZStats.df), num_string(MZDZStats.tstat), ...
    p_relation_string(pMZDZ))
fprintf('Falconer estimates: h2 = %s; c2 = %s. Heritable = %s.\n', ...
    r_string(h2), r_string(c2), yes_no(SupportsTopographicHeritability))
fprintf(['Raw R distributions: MZ range %s to %s; DZ range %s to %s; ' ...
    'unrelated range %s to %s.\n'], ...
    r_string(min(MZR)), r_string(max(MZR)), ...
    r_string(min(DZR)), r_string(max(DZR)), ...
    r_string(min(UnrelatedR)), r_string(max(UnrelatedR)))
fprintf(['Fisher-z values entered in the Welch test: MZ mean = %s, SD = %s; ' ...
    'DZ mean = %s, SD = %s.\n'], ...
    num_string(mean(MZZ), 4), num_string(std(MZZ), 4), ...
    num_string(mean(DZZ), 4), num_string(std(DZZ), 4))
fprintf(['The unrelated reference contained %s unique peak-positive participants ' ...
    'and %s non-sibling pairwise correlations. It was not entered in an ' ...
    'inferential test.\n'], n_string(nParticipants), n_string(numel(UnrelatedR)))

TopographyResults = struct('rMZ', rMZ, 'rDZ', rDZ, 'rUnrelated', rUnrelated, ...
    'sdMZ', sdMZ, 'sdDZ', sdDZ, 'sdUnrelated', sdUnrelated, ...
    'MZR', MZR, 'DZR', DZR, 'UnrelatedR', UnrelatedR, 'MZZ', MZZ, 'DZZ', DZZ, ...
    'nPeakPositiveParticipants', nParticipants, 'nChannels', nChannels, ...
    'tMZDZ', MZDZStats.tstat, 'dfMZDZ', MZDZStats.df, 'pMZDZ', pMZDZ, ...
    'h2', h2, 'c2', c2, ...
    'SupportsHeritability', SupportsTopographicHeritability);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Results text

section_header('RESULTS TEXT')

ResultsText = {'--- Iota peak prevalence ---', twin_intro_results_text(TwinSummary), ...
    '--- Intraclass correlations of twin peak properties ---'};
for MeasureIdx = 1:numel(PeakResults)
    ResultsText{end+1} = peak_results_text(PeakResults(MeasureIdx));
end
ResultsText{end+1} = '--- Structural equation models of twin peak properties ---';
for MeasureIdx = 1:numel(PeakResults)
    ResultsText{end+1} = ace_results_text(PeakResults(MeasureIdx));
end
ResultsText{end+1} = '--- Topographic similarity and heritability ---';
ResultsText{end+1} = topography_results_text(TopographyResults);
FinalText = strjoin(ResultsText, sprintf('\n\n'));
FinalText = [FinalText, sprintf('\n\n--- Figure 6 pair statistics ---\n'), FigureStatisticsText];
fprintf('%s\n', FinalText)

% Copy-and-paste text for the paper.
File = fopen(fullfile(ResultsFolder, 'Results6_Twins_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, 'Iota in twin children\n\n%s\n', FinalText);
fclose(File);

MethodsText = twin_methods_text();
section_header('METHODS TEXT')
fprintf('%s\n', MethodsText)
MethodsFile = fopen(fullfile(ResultsFolder, 'Results6_Twins_methods.txt'), 'w', 'n', 'UTF-8');
fprintf(MethodsFile, '%s\n', MethodsText);
fclose(MethodsFile);
save(fullfile(ResultsFolder, 'Results6_Twins_results.mat'), ...
    'TwinSummary', 'PeakResults', 'TopographyResults', 'FinalText', ...
    'FigureStatisticsText', 'MethodsText', 'Parameters')
diary off


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Result = calculate_twin_icc(Data, Alpha)
Data = Data(all(isfinite(Data), 2), :);
[ICCValue, LowerCI, UpperCI] = ICC(Data, '1-1', Alpha);
Result = struct('ICC', ICCValue, 'CI', [LowerCI, UpperCI], ...
    'N', size(Data, 1));
end

function Result = calculate_pair_correlation(Data)
Data = Data(all(isfinite(Data), 2), :);
if size(Data, 1) < 3
    R = NaN;
    P = NaN;
else
    [R, P] = corr(Data(:, 1), Data(:, 2));
end
Result = struct('R', R, 'p', P, 'N', size(Data, 1));
end

function print_icc(GroupName, Result)
fprintf('%s: ICC(1,1) = %s, 95%% CI %s, pairs = %s.\n', ...
    GroupName, r_string(Result.ICC), ci_string(Result.CI), n_string(Result.N))
end

function print_ace(Result, MZData, DZData, Units)
fprintf(['SEM input: MZ = %s pair rows (%s complete pairs, %s singleton rows, ' ...
    '%s observed values); DZ = %s pair rows (%s complete pairs, %s singleton ' ...
    'rows, %s observed values).\n'], ...
    n_string(Result.N(1)), n_string(Result.NComplete(1)), ...
    n_string(Result.NSingleton(1)), n_string(Result.NObservations(1)), ...
    n_string(Result.N(2)), n_string(Result.NComplete(2)), ...
    n_string(Result.NSingleton(2)), n_string(Result.NObservations(2)))
print_sem_data_summary('MZ', MZData, Units)
print_sem_data_summary('DZ', DZData, Units)

ModelNames = {'ACE', 'AE', 'CE'};
BestAIC = Result.BestFit.AIC;
DeltaAIC = nan(size(ModelNames));
for ModelIdx = 1:numel(ModelNames)
    Model = Result.Fits.(ModelNames{ModelIdx});
    if Model.Converged
        DeltaAIC(ModelIdx) = Model.AIC - BestAIC;
        DeltaText = num_string(DeltaAIC(ModelIdx));
    else
        DeltaText = 'not applicable';
    end
    fprintf('%s model:\n', Model.Name)
    fprintf(['  Converged = %s (optimizer exit flag = %s; iterations = %s; ' ...
        'function evaluations = %s).\n'], ...
        yes_no(Model.Converged), n_string(Model.ExitFlag), ...
        n_string(Model.Iterations), n_string(Model.FunctionEvaluations))
    fprintf('  Optimizer message: %s\n', strtrim(Model.OptimizerMessage))
    fprintf(['  log likelihood = %s; -2LL = %s; free parameters (k) = %s; ' ...
        'AIC = %s; delta AIC = %s.\n'], ...
        num_string(Model.LogLikelihood, 4), num_string(Model.Deviance, 4), ...
        n_string(Model.nParameters), num_string(Model.AIC, 4), DeltaText)
    fprintf('  Common mean = %s %s; total variance = %s %s^2.\n', ...
        num_string(Model.Mean, 4), Units, num_string(Model.TotalVariance, 4), Units)
    fprintf(['  Path parameters (squared to obtain variances; sign not ' ...
        'interpreted): a = %s, c = %s, e = %s.\n'], ...
        num_string(Model.Paths(1), 4), num_string(Model.Paths(2), 4), ...
        num_string(Model.Paths(3), 4))
    fprintf(['  Variance components (original scale): A = %s, C = %s, E = %s.\n'], ...
        num_string(Model.Components(1), 4), num_string(Model.Components(2), 4), ...
        num_string(Model.Components(3), 4))
    fprintf(['  Standardized variance proportions: A = %s, C = %s, E = %s.\n'], ...
        num_string(Model.Proportions(1), 4), num_string(Model.Proportions(2), 4), ...
        num_string(Model.Proportions(3), 4))
    fprintf(['  Expected covariance: MZ = %s, DZ = %s; implied correlation: ' ...
        'MZ = %s, DZ = %s.\n'], ...
        num_string(Model.ExpectedMZCovariance, 4), ...
        num_string(Model.ExpectedDZCovariance, 4), ...
        r_string(Model.ImpliedMZCorrelation, 4), ...
        r_string(Model.ImpliedDZCorrelation, 4))
end
CloseModels = ModelNames(DeltaAIC <= 2 + 1e-8);
fprintf('Lowest-AIC model: %s. Models within 2 AIC units: %s.\n', ...
    Result.BestModel, strjoin(CloseModels, ', '))
end

function print_sem_data_summary(GroupName, Data, Units)
Values = Data(isfinite(Data));
if isempty(Values)
    fprintf('  %s observed values: none.\n', GroupName)
    return
end
fprintf('  %s observed values: mean = %s %s, SD = %s %s, range = %s to %s %s.\n', ...
    GroupName, num_string(mean(Values), 4), Units, num_string(std(Values), 4), Units, ...
    num_string(min(Values), 4), num_string(max(Values), 4), Units)
end

function Z = fisher_z(R)
R = min(max(R, -.999999), .999999);
Z = atanh(R);
end

function Text = twin_intro_results_text(Result)
Text = sprintf([ ...
    'Iota peaks were detected in %s/%s (~%s) individuals (Figure 6A).'], ...
    n_string(Result.nIotaPeaks), n_string(Result.nIndividuals), ...
    pct_string(Result.nIotaPeaks / Result.nIndividuals));
end

function Text = peak_results_text(Result)
Text = sprintf([ ...
    'REM iota %s showed an ICC(1,1) of %s in MZ twins (95%% CI %s; ' ...
    'N = %s pairs) and %s in DZ twins (95%% CI %s; N = %s pairs).'], ...
    Result.Name, r_string(Result.MZICC.ICC), ci_string(Result.MZICC.CI), ...
    n_string(Result.MZICC.N), r_string(Result.DZICC.ICC), ...
    ci_string(Result.DZICC.CI), n_string(Result.DZICC.N));
end

function Text = ace_results_text(Result)
ACE = Result.ACE;
Components = ACE.BestFit.Proportions;
Text = sprintf([ ...
    'For %s, the %s model had the lowest AIC (%s; N_MZ = %s pairs, N_DZ = %s pairs), with '], ...
    Result.Name, ...
    ACE.BestModel, num_string(ACE.BestFit.AIC), n_string(ACE.N(1)), ...
    n_string(ACE.N(2)));
ComponentLabels = {'A', 'C', 'E'};
Parts = {};
for ComponentIdx = 1:numel(ComponentLabels)
    if contains(ACE.BestModel, ComponentLabels{ComponentIdx})
        Parts{end+1} = [ComponentLabels{ComponentIdx}, ' = ', r_string(Components(ComponentIdx))];
    end
end
Text = [Text, strjoin(Parts, ' and '), '.'];
end

function Text = topography_results_text(Result)
Text = sprintf([ ...
    'MZ r = %s %s %s (mean %s SD; N = %s pairs), DZ r = %s %s %s (N = %s pairs), ' ...
    'and r = %s %s %s in unrelated participants (N = %s pairs). ' ...
    'Welch''s t(%s) = %s, p %s. Falconer''s estimates: h2 = %s and c2 = %s.'], ...
    r_string(Result.rMZ), char(177), r_string(Result.sdMZ), char(177), n_string(numel(Result.MZR)), ...
    r_string(Result.rDZ), char(177), r_string(Result.sdDZ), n_string(numel(Result.DZR)), ...
    r_string(Result.rUnrelated), char(177), r_string(Result.sdUnrelated), ...
    n_string(numel(Result.UnrelatedR)), ...
    num_string(Result.dfMZDZ), num_string(Result.tMZDZ), ...
    p_relation_string(Result.pMZDZ), ...
    r_string(Result.h2), r_string(Result.c2));
end

function Text = yes_no(Value)
if Value; Text = 'yes'; else; Text = 'no'; end
end



function print_figure_statistics(MetadataStruct, Measures, MeasureTitles, Alpha)
% Supplemental numerical output matching the plotted, unmodified values.
Labels = {'MZ', 'DZ'};
ZygIdxs = {find(MetadataStruct.Twin1.Zygosity == 1), ...
    find(MetadataStruct.Twin1.Zygosity == 2)};
%%% (a) Peak prevalence per zygosity (descriptive, Fig 7A)
fprintf('Twin pair iota peak prevalence:\n');
for ZygIdx = 1:2
    Idxs = ZygIdxs{ZygIdx};
    T1HasPeak = ~isnan(MetadataStruct.Twin1.R_PeakFrequency_Iota(Idxs));
    T2HasPeak = ~isnan(MetadataStruct.Twin2.R_PeakFrequency_Iota(Idxs));
    nBoth    = nnz(T1HasPeak & T2HasPeak);
    nOne     = nnz(xor(T1HasPeak, T2HasPeak));
    nNeither = nnz(~T1HasPeak & ~T2HasPeak);
    nTot     = numel(Idxs);
    fprintf('  %s (pairs = %s): both = %s (%s), one only = %s (%s), neither = %s (%s)\n', ...
        Labels{ZygIdx}, n_string(nTot), ...
        n_string(nBoth),    pct_string(nBoth/nTot), ...
        n_string(nOne),     pct_string(nOne/nTot), ...
        n_string(nNeither), pct_string(nNeither/nTot));
end


%%% (b) Within-pair correlations per measure x zygosity (matches Fig 7B)
% Stores correlations + p + N per zygosity for the Fisher z step below.
rMZ = nan(1, numel(Measures)); pMZ = rMZ; nMZpair = rMZ;
rDZ = nan(1, numel(Measures)); pDZ = rDZ; nDZpair = rDZ;

for MeasureIdx = 1:numel(Measures)
    Measure = Measures{MeasureIdx};
    for ZygIdx = 1:2
        D1 = MetadataStruct.Twin1.(Measure)(ZygIdxs{ZygIdx});
        D2 = MetadataStruct.Twin2.(Measure)(ZygIdxs{ZygIdx});
        Valid = isfinite(D1) & isfinite(D2);
        if nnz(Valid) >= 3
            [r, p] = corr(D1(Valid), D2(Valid));
        else
            r = NaN; p = NaN;
        end
        if ZygIdx == 1
            rMZ(MeasureIdx) = r; pMZ(MeasureIdx) = p; nMZpair(MeasureIdx) = nnz(Valid);
        else
            rDZ(MeasureIdx) = r; pDZ(MeasureIdx) = p; nDZpair(MeasureIdx) = nnz(Valid);
        end
    end
end

fprintf('\nWithin-pair Pearson correlations (twin 1 vs twin 2):\n');
for MeasureIdx = 1:numel(Measures)
    fprintf('  %s\n', MeasureTitles{MeasureIdx});
    fprintf('    MZ: %s\n', corr_fragment(rMZ(MeasureIdx), pMZ(MeasureIdx), nMZpair(MeasureIdx), 'twin pairs'));
    fprintf('    DZ: %s\n', corr_fragment(rDZ(MeasureIdx), pDZ(MeasureIdx), nDZpair(MeasureIdx), 'twin pairs'));
end


%%% (c) Fisher's z: MZ vs DZ correlation comparison per measure
% --- new (replaces "rcomparison stat todo" in the paper). Independent
% samples (MZ pairs and DZ pairs are different families), so Fisher's z
% is the right test (Steiger's would be wrong here).
fprintf('\nMZ vs DZ correlation difference (Fisher''s z, independent samples):\n');
for MeasureIdx = 1:numel(Measures)
    if isfinite(rMZ(MeasureIdx)) && isfinite(rDZ(MeasureIdx)) && ...
            nMZpair(MeasureIdx) > 3 && nDZpair(MeasureIdx) > 3 && ...
            abs(rMZ(MeasureIdx)) < 1 && abs(rDZ(MeasureIdx)) < 1
        Out = compare_corr_fisher(rMZ(MeasureIdx), nMZpair(MeasureIdx), ...
                                  rDZ(MeasureIdx), nDZpair(MeasureIdx), 'both', Alpha, 'twin pairs');
        fprintf('  %s: %s (%s)\n', MeasureTitles{MeasureIdx}, ...
            stat_fragment(Out), sig_phrase(Out.p));
    else
        fprintf('  %s: insufficient data\n', MeasureTitles{MeasureIdx});
    end
end


%%% (d) Falconer's ACE model per measure
% Supplementary descriptive estimates; SEM above is the primary peak heritability analysis. Reasonable
% only when rMZ > rDZ; otherwise A goes negative (clipped to 0% in the
% reported percentage but the raw value remains visible).
fprintf('\nFalconer''s ACE decomposition per measure (h^2 = 2*(rMZ - rDZ)):\n');
for MeasureIdx = 1:numel(Measures)
    if isfinite(rMZ(MeasureIdx)) && isfinite(rDZ(MeasureIdx))
        FragACE = falconer_fragment(rMZ(MeasureIdx), rDZ(MeasureIdx));
        fprintf('  %s: %s\n', MeasureTitles{MeasureIdx}, FragACE);
    else
        fprintf('  %s: insufficient data\n', MeasureTitles{MeasureIdx});
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end

function print_analysis_specification(Alpha)
fprintf(['Nominal alpha = %s. No multiple-testing correction was applied within ' ...
    'these twin analyses.\n\n'], num_string(Alpha, 3))
fprintf([ ...
    'ICC analysis\n' ...
    '  ICC(1,1) was calculated separately in MZ and DZ pairs and was used ' ...
    'descriptively. Estimates, 95%% confidence intervals, and complete-pair ' ...
    'sample sizes are reported; no test of ICC = 0 is used.\n\n' ...
    'Structural equation models\n' ...
    '  Raw twin measurements, not ICC estimates, were fitted by maximum ' ...
    'likelihood. One common mean and one common total variance were assumed ' ...
    'across twin order and zygosity. The expected covariance was A+C in MZ ' ...
    'pairs and 0.5A+C in DZ pairs, with total variance A+C+E. ACE, AE ' ...
    '(C fixed to 0), and CE (A fixed to 0) models were fitted. Variance ' ...
    'components were constrained to be non-negative by estimating squared ' ...
    'paths. Singleton rows, when present, contributed their univariate ' ...
    'likelihood. No age or sex covariates were included.\n' ...
    '  AIC was calculated as -2 log likelihood + 2k. The converged model ' ...
    'with the lowest AIC was selected, and every model''s delta AIC relative ' ...
    'to that minimum is reported. Models within 2 AIC units are identified ' ...
    'to show model-selection uncertainty. No likelihood-ratio tests or ' ...
    'confidence intervals for the SEM components were calculated.\n\n' ...
    'Topographic analysis\n' ...
    '  Each pairwise value was a Pearson correlation across channels. Raw ' ...
    'r-values are used for the reported means, SDs, and Falconer estimates. ' ...
    'Fisher-z values are used only for the two-sided MZ-DZ Welch test. The ' ...
    'unrelated distribution contains all possible pairs of unique ' ...
    'peak-positive participants after sibling pairs were removed; it is ' ...
    'descriptive and is not treated as a set of independent observations.\n'])
end

function Text = twin_methods_text()
Paragraphs = cell(3, 1);
Paragraphs{1} = [ ...
    'Within-pair similarity of REM iota peak frequency, amplitude, and ' ...
    'bandwidth was quantified separately in monozygotic (MZ) and dizygotic ' ...
    '(DZ) twins using a one-way random-effects, single-measure intraclass ' ...
    'correlation coefficient [ICC(1,1)]. ICCs were used as descriptive ' ...
    'measures that could be compared with night-to-night consistency and ' ...
    'were reported with 95% confidence intervals. For Figure 6B, Pearson ' ...
    'correlations between twin 1 and twin 2 were calculated for each peak ' ...
    'measure using the original plotted values. MZ and DZ correlations ' ...
    'were compared using two-sided independent-sample Fisher z tests. ' ...
    'For ICC/SEM, frequency and bandwidth analyses were restricted to pairs ' ...
    'in which both twins had a detected peak. For amplitude analyses, ' ...
    'amplitude was set to 0 when REM data were available but no iota peak ' ...
    'was detected.'];
Paragraphs{2} = [ ...
    'Heritability of the peak variables was assessed independently using ' ...
    'structural equation models based on the Tarokh OpenMx example script. ' ...
    'Raw twin-pair measurements, rather than ICC estimates, were entered ' ...
    'into the models. Variance was partitioned into additive genetic (A), ' ...
    'shared environmental (C), and unique environmental and measurement-error ' ...
    '(E) components. ACE, AE, and CE models were fitted by maximum ' ...
    'likelihood, and the model with the lowest Akaike information criterion ' ...
    '(AIC) was selected. All model AICs and differences from the lowest AIC ' ...
    'were reported in the statistical appendix.'];
Paragraphs{3} = [ ...
    'Topographies were calculated over each participant''s custom ' ...
    'iota-frequency band, and only participants with a detected peak were ' ...
    'included. Spatial similarity was quantified as the Pearson correlation ' ...
    'across channels within each twin pair. The heritability of iota ' ...
    'topographies was first assessed by comparing MZ and DZ correlations ' ...
    'using a two-sided Welch''s t-test. r-values were Fisher-z transformed ' ...
    'for this test. Heritability was further quantified from the mean raw ' ...
    'correlations using Falconer''s estimate, h2 = 2(rMZ-rDZ), with shared ' ...
    'environmental contributions estimated as c2 = 2rDZ-rMZ. Correlations ' ...
    'among unrelated peak-positive participants were reported for ' ...
    'qualitative comparison only.'];
Text = strjoin(Paragraphs, sprintf('\n\n'));
end
