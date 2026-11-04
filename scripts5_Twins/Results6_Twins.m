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
    print_ace(ACE, MZData, DZData)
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

ResultsText = cell(numel(PeakResults) + 2, 1);
ResultsText{1} = twin_intro_results_text(TwinSummary);
for MeasureIdx = 1:numel(PeakResults)
    ResultsText{MeasureIdx + 1} = peak_results_text(PeakResults(MeasureIdx));
end
ResultsText{end} = topography_results_text(TopographyResults);
FinalText = strjoin(ResultsText, sprintf('\n\n'));
fprintf('%s\n', FinalText)

% Copy-and-paste text for the paper.
File = fopen(fullfile(ResultsFolder, 'Results6_Twins_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, 'Iota in twin children\n\n%s\n', FinalText);
fclose(File);

save(fullfile(ResultsFolder, 'Results6_Twins_results.mat'), ...
    'TwinSummary', 'PeakResults', 'TopographyResults', 'FinalText')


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

function print_ace(Result, MZData, DZData)
fprintf(['SEM input: MZ = %s pair rows (%s complete pairs, %s singleton rows, ' ...
    '%s observed values); DZ = %s pair rows (%s complete pairs, %s singleton ' ...
    'rows, %s observed values).\n'], ...
    n_string(Result.N(1)), n_string(Result.NComplete(1)), ...
    n_string(Result.NSingleton(1)), n_string(Result.NObservations(1)), ...
    n_string(Result.N(2)), n_string(Result.NComplete(2)), ...
    n_string(Result.NSingleton(2)), n_string(Result.NObservations(2)))
print_sem_data_summary('MZ', MZData)
print_sem_data_summary('DZ', DZData)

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
    fprintf('  Common mean = %s; total variance = %s.\n', ...
        num_string(Model.Mean, 4), num_string(Model.TotalVariance, 4))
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

function print_sem_data_summary(GroupName, Data)
Values = Data(isfinite(Data));
if isempty(Values)
    fprintf('  %s observed values: none.\n', GroupName)
    return
end
fprintf('  %s observed values: mean = %s, SD = %s, range = %s to %s.\n', ...
    GroupName, num_string(mean(Values), 4), num_string(std(Values), 4), ...
    num_string(min(Values), 4), num_string(max(Values), 4))
end

function Z = fisher_z(R)
R = min(max(R, -.999999), .999999);
Z = atanh(R);
end

function Text = twin_intro_results_text(Result)
Text = sprintf([ ...
    'An iota peak was detected in %s/%s (~%s) individuals (Figure 6A). ' ...
    'Notably, when iota peaks were present, their frequencies were extremely ' ...
    'correlated in monozygotic twins (r = %s, p %s), more so than in ' ...
    'dizygotic twins (r = %s, p %s).'], ...
    n_string(Result.nIotaPeaks), n_string(Result.nIndividuals), ...
    pct_string(Result.nIotaPeaks / Result.nIndividuals), ...
    r_string(Result.MZFrequency.R), p_relation_string(Result.MZFrequency.p), ...
    r_string(Result.DZFrequency.R), p_relation_string(Result.DZFrequency.p));
end

function Text = peak_results_text(Result)
ACE = Result.ACE;
Components = ACE.BestFit.Proportions;
if Result.SupportsHeritability
    Conclusion = ['Together, these results support a genetic contribution to ', ...
        Result.Name, '.'];
else
    Conclusion = ['No clear evidence of heritability was found for ', ...
        Result.Name, '.'];
end

Text = sprintf([ ...
    'REM iota %s showed an ICC(1,1) of %s in MZ twins (95%% CI %s; ' ...
    'pairs = %s) and %s in DZ twins (95%% CI %s; pairs = %s). ' ...
    'The %s model ' ...
    'had the lowest AIC (%s; MZ pairs = %s and DZ pairs = %s), with ' ...
    'A = %s, C = %s, and E = %s. %s'], ...
    Result.Name, r_string(Result.MZICC.ICC), ci_string(Result.MZICC.CI), ...
    n_string(Result.MZICC.N), r_string(Result.DZICC.ICC), ...
    ci_string(Result.DZICC.CI), n_string(Result.DZICC.N), ...
    ACE.BestModel, num_string(ACE.BestFit.AIC), n_string(ACE.N(1)), ...
    n_string(ACE.N(2)), r_string(Components(1)), ...
    r_string(Components(2)), r_string(Components(3)), Conclusion);
end

function Text = topography_results_text(Result)
if Result.SupportsHeritability
    Conclusion = ['REM iota topography was significantly more similar in MZ than DZ twins, ' ...
        'supporting a genetic contribution to its spatial distribution.'];
elseif Result.rMZ > Result.rDZ
    Conclusion = ['Although mean REM iota topographic similarity was greater in MZ than DZ twins, ' ...
        'the difference was not statistically significant.'];
else
    Conclusion = 'REM iota topographic similarity was not greater in MZ than DZ twins.';
end

Text = sprintf([ ...
    'Mean REM iota topographic similarity was r = %s +- %s in MZ twins ' ...
    '(pairs = %s), r = %s +- %s in DZ twins (pairs = %s), and ' ...
    'r = %s +- %s in unrelated participants (pairs = %s). The unrelated ' ...
    'pairs were included for qualitative comparison only. The MZ-DZ comparison ' ...
    'gave Welch''s t(%s) = %s, p %s. Falconer''s estimates were h2 = %s and ' ...
    'c2 = %s. %s'], ...
    r_string(Result.rMZ), r_string(Result.sdMZ), n_string(numel(Result.MZR)), ...
    r_string(Result.rDZ), r_string(Result.sdDZ), n_string(numel(Result.DZR)), ...
    r_string(Result.rUnrelated), r_string(Result.sdUnrelated), ...
    n_string(numel(Result.UnrelatedR)), ...
    num_string(Result.dfMZDZ), num_string(Result.tMZDZ), ...
    p_relation_string(Result.pMZDZ), ...
    r_string(Result.h2), r_string(Result.c2), Conclusion);
end

function Text = yes_no(Value)
if Value; Text = 'yes'; else; Text = 'no'; end
end

