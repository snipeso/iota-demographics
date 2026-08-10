% Twin analyses for REM iota peak properties and topography.
% Run Analysis1_Twins first to create TwinData.mat.
% made by codex
clear
clc


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

Parameters = twinParameters();
Alpha = Parameters.Stats.Alpha;
CacheFolder = Parameters.Paths.Cache;
ResultsFolder = check_folder(fullfile(Parameters.Paths.Results, 'Stats'));

DiaryFile = fullfile(ResultsFolder, 'StatsNew_output.txt');
if isfile(DiaryFile); delete(DiaryFile); end
diary(DiaryFile)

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
    PeakResults(MeasureIdx).MZICC = MZICC;
    PeakResults(MeasureIdx).DZICC = DZICC;
    PeakResults(MeasureIdx).ACE = ACE;

    fprintf('\n--- %s ---\n', MeasureNames{MeasureIdx})
    print_icc('MZ', MZICC)
    print_icc('DZ', DZICC)
    print_ace(ACE)
end

TwinSummary = struct( ...
    'nIotaPeaks', nnz(HasIotaPeak), ...
    'nIndividuals', numel(HasIotaPeak), ...
    'MZFrequency', calculate_pair_correlation(PeakFrequency(MZRows, :)), ...
    'DZFrequency', calculate_pair_correlation(PeakFrequency(DZRows, :)));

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
UnrelatedZ = fisher_z(UnrelatedR);
rMZ = tanh(mean(MZZ));
rDZ = tanh(mean(DZZ));
rUnrelated = tanh(mean(UnrelatedZ));
sdMZ = std(MZR);
sdDZ = std(DZR);
sdUnrelated = std(UnrelatedR);

[~, pMZDZ, ~, MZDZStats] = ttest2(MZZ, DZZ, 'Vartype', 'unequal');

[~, TopographyACE] = falconer_fragment(rMZ, rDZ);
h2 = TopographyACE(1);
c2 = TopographyACE(2);
SupportsTopographicHeritability = rMZ > rDZ && pMZDZ < Alpha;

fprintf(['MZ: mean R = %s +- %s, N = %s pairs; ' ...
    'DZ: mean R = %s +- %s, N = %s pairs; ' ...
    'unrelated: mean R = %s +- %s, N = %s pairs. Means were calculated in ' ...
    'Fisher-z space and transformed back to R.\n'], ...
    r_string(rMZ), r_string(sdMZ), n_string(numel(MZR)), ...
    r_string(rDZ), r_string(sdDZ), n_string(numel(DZR)), ...
    r_string(rUnrelated), r_string(sdUnrelated), n_string(numel(UnrelatedR)))
fprintf('MZ vs DZ Welch test on Fisher-z values: t(%s) = %s, p %s.\n', ...
    num_string(MZDZStats.df), num_string(MZDZStats.tstat), ...
    p_relation_string(pMZDZ))
fprintf('Falconer estimates: h2 = %s; c2 = %s. Heritable = %s.\n', ...
    r_string(h2), r_string(c2), yes_no(SupportsTopographicHeritability))

TopographyResults = struct('rMZ', rMZ, 'rDZ', rDZ, 'rUnrelated', rUnrelated, ...
    'sdMZ', sdMZ, 'sdDZ', sdDZ, 'sdUnrelated', sdUnrelated, ...
    'MZR', MZR, 'DZR', DZR, 'UnrelatedR', UnrelatedR, ...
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

save(fullfile(ResultsFolder, 'StatsNew_results.mat'), ...
    'TwinSummary', 'PeakResults', 'TopographyResults', 'FinalText')
diary off
remove_console_markup(DiaryFile)


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Result = calculate_twin_icc(Data, Alpha)
Data = Data(all(isfinite(Data), 2), :);
[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ...
    ICC(Data, '1-1', Alpha);
Result = struct('ICC', ICCValue, 'CI', [LowerCI, UpperCI], 'F', FValue, ...
    'df', [DF1, DF2], 'p', PValue, 'N', size(Data, 1));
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
fprintf('%s: ICC(1,1) = %s, 95%% CI %s, F(%s, %s) = %s, p %s, N = %s pairs.\n', ...
    GroupName, r_string(Result.ICC), ci_string(Result.CI), ...
    n_string(Result.df(1)), n_string(Result.df(2)), num_string(Result.F), ...
    p_relation_string(Result.p), n_string(Result.N))
end

function print_ace(Result)
ModelNames = {'ACE', 'AE', 'CE'};
for ModelIdx = 1:numel(ModelNames)
    Model = Result.Fits.(ModelNames{ModelIdx});
    fprintf('%s: -2LL = %s, k = %s, AIC = %s; A = %s, C = %s, E = %s.\n', ...
        Model.Name, num_string(Model.Deviance), n_string(Model.nParameters), ...
        num_string(Model.AIC), r_string(Model.Proportions(1)), ...
        r_string(Model.Proportions(2)), r_string(Model.Proportions(3)))
end
fprintf('Selected %s because it had the lowest AIC.\n', Result.BestModel)
end

function Z = fisher_z(R)
R = min(max(R, -.999999), .999999);
Z = atanh(R);
end

function Text = twin_intro_results_text(Result)
Text = sprintf([ ...
    'An iota peak was detected in %s/%s (~%s) individuals (Figure 6A). ' ...
    'Notably, when iota peaks were present, their frequencies were extremely ' ...
    'correlated in monozygotic twins (R = %s, p %s), more so than in ' ...
    'dizygotic twins (R = %s, p %s).'], ...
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
    'REM iota %s showed an ICC(1,1) of %s in MZ twins (95%% CI %s), ' ...
    'F(%s, %s) = %s, p %s, N = %s pairs, and %s in DZ twins ' ...
    '(95%% CI %s), F(%s, %s) = %s, p %s, N = %s pairs. The %s model ' ...
    'had the lowest AIC (%s; N = %s MZ pairs and %s DZ pairs), with ' ...
    'A = %s, C = %s, and E = %s. %s'], ...
    Result.Name, r_string(Result.MZICC.ICC), ci_string(Result.MZICC.CI), ...
    n_string(Result.MZICC.df(1)), n_string(Result.MZICC.df(2)), ...
    num_string(Result.MZICC.F), p_relation_string(Result.MZICC.p), ...
    n_string(Result.MZICC.N), r_string(Result.DZICC.ICC), ...
    ci_string(Result.DZICC.CI), n_string(Result.DZICC.df(1)), ...
    n_string(Result.DZICC.df(2)), num_string(Result.DZICC.F), ...
    p_relation_string(Result.DZICC.p), n_string(Result.DZICC.N), ...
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
    'Mean REM iota topographic similarity was R = %s +- %s in MZ twins ' ...
    '(N = %s pairs), R = %s +- %s in DZ twins (N = %s pairs), and ' ...
    'R = %s +- %s in unrelated participants (N = %s pairs). The unrelated ' ...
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


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% METHODS TEXT
%{
REM iota peak heritability was assessed using structural equation models
based on the Tarokh OpenMx example script. For peak-amplitude analyses,
amplitudes were set to 0 when REM data were available but no iota peak was
detected. Peak-frequency and bandwidth analyses were restricted to pairs
in which both twins had a detected peak. ICC(1,1) was calculated separately
for MZ and DZ twins. For the descriptive comparison shown in Figure 6B,
Pearson correlations were also calculated between twin 1 and twin 2 peak
frequencies, using pairs in which both twins had a detected peak. Variance
was partitioned into additive genetic (A), shared environmental (C), and
unique environmental and measurement-error (E) components. ACE, AE, and CE
models were fitted by maximum likelihood, and the model with the lowest AIC
was selected.

REM iota topographies were calculated over each participant's custom
iota-frequency band, and only participants with a detected iota peak were
included. Pearson correlations were calculated across channels for each
twin and unrelated pair. R-values were Fisher-z transformed prior to
averaging and analysis, and MZ and DZ correlations were compared using a
two-sided Welch's t-test. Mean R-values were back-transformed and reported
as mean +- SD, with SD calculated from the raw pairwise R-values. Unrelated
pairs were formed from peak-positive participants after listed sibling
pairs had been excluded and were reported for qualitative comparison only.
Topographic heritability was estimated using Falconer's formula,
h2 = 2(rMZ-rDZ), and
shared environmental contributions were estimated as c2 = 2rDZ-rMZ.
%}
