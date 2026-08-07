% Twin analyses for REM iota peak properties and topography.
% Run Analysis1_Twins first to create TwinData.mat.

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

MeasureFields = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', ...
    'R_PeakBandwidth_Iota'};
MeasureNames = {'peak frequency', 'peak amplitude', 'peak bandwidth'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Peak variables: ICC and structural ACE models

section_header('REM iota peak variables')

PeakResults = struct();
GeneticP = nan(numel(MeasureFields), 1);

for MeasureIdx = 1:numel(MeasureFields)
    MeasureField = MeasureFields{MeasureIdx};
    PeakData = [MetadataStruct.Twin1.(MeasureField), ...
        MetadataStruct.Twin2.(MeasureField)];
    PeakFrequency = [MetadataStruct.Twin1.R_PeakFrequency_Iota, ...
        MetadataStruct.Twin2.R_PeakFrequency_Iota];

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
    GeneticP(MeasureIdx) = ACE.GeneticTest.p;

    fprintf('\n--- %s ---\n', MeasureNames{MeasureIdx})
    print_icc('MZ', MZICC)
    print_icc('DZ', DZICC)
    print_ace(ACE)
end

[~, ~, ~, GeneticPFDR] = fdr_bh(GeneticP, Alpha, 'pdep', 'no');
for MeasureIdx = 1:numel(PeakResults)
    PeakResults(MeasureIdx).GeneticP_FDR = GeneticPFDR(MeasureIdx);
    BestModel = PeakResults(MeasureIdx).ACE.BestModel;
    ModelIncludesA = ismember(BestModel, {'ACE', 'AE'});
    PeakResults(MeasureIdx).SupportsHeritability = ...
        ModelIncludesA && GeneticPFDR(MeasureIdx) < Alpha;

    fprintf('%s decision: best model = %s; genetic p_FDR %s; heritable = %s.\n', ...
        PeakResults(MeasureIdx).Name, BestModel, ...
        p_relation_string(GeneticPFDR(MeasureIdx)), ...
        yes_no(PeakResults(MeasureIdx).SupportsHeritability));
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Topography: Markovic spatial correlations and Falconer's estimate

section_header('REM iota topography')

REMStageIdx = find(ScoringIndexes == 1, 1);
IotaBandIdx = find(strcmp(BandLabels, 'Iota'), 1);
Topographies = squeeze(PeriodicTopographies(:, :, :, REMStageIdx, IotaBandIdx));
nTwinPairs = size(Topographies, 1);
HasIotaPeak = [isfinite(MetadataStruct.Twin1.R_PeakFrequency_Iota), ...
    isfinite(MetadataStruct.Twin2.R_PeakFrequency_Iota)];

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

GroupZ = [MZZ; DZZ; UnrelatedZ];
Group = [ones(numel(MZZ), 1); 2*ones(numel(DZZ), 1); ...
    3*ones(numel(UnrelatedZ), 1)]; % 1=MZ, 2=DZ, 3=unrelated
[GroupP, ANOVATable, ANOVAStats] = anova1(GroupZ, Group, 'off');
TukeyTests = multcompare(ANOVAStats, 'CType', 'tukey-kramer', 'Display', 'off');

GroupF = ANOVATable{2, 5};
GroupDF1 = ANOVATable{2, 3};
GroupDF2 = ANOVATable{3, 3};
pMZDZ = tukey_p(TukeyTests, 1, 2);
pMZUnrelated = tukey_p(TukeyTests, 1, 3);
pDZUnrelated = tukey_p(TukeyTests, 2, 3);

[~, TopographyACE] = falconer_fragment(rMZ, rDZ);
h2 = TopographyACE(1);
c2 = TopographyACE(2);
SupportsTopographicHeritability = rMZ > rDZ && pMZDZ < Alpha;

fprintf('MZ: r = %s, N = %s pairs; DZ: r = %s, N = %s pairs; unrelated: r = %s, N = %s pairs.\n', ...
    r_string(rMZ), n_string(numel(MZR)), r_string(rDZ), n_string(numel(DZR)), ...
    r_string(rUnrelated), n_string(numel(UnrelatedR)))
fprintf('Group ANOVA: F(%s, %s) = %s, p %s.\n', n_string(GroupDF1), ...
    n_string(GroupDF2), num_string(GroupF), p_relation_string(GroupP))
fprintf('Tukey tests: MZ vs DZ p %s; MZ vs unrelated p %s; DZ vs unrelated p %s.\n', ...
    p_relation_string(pMZDZ), p_relation_string(pMZUnrelated), ...
    p_relation_string(pDZUnrelated))
fprintf('Falconer estimates: h2 = %s; c2 = %s. Heritable = %s.\n', ...
    r_string(h2), r_string(c2), yes_no(SupportsTopographicHeritability))

TopographyResults = struct('rMZ', rMZ, 'rDZ', rDZ, 'rUnrelated', rUnrelated, ...
    'MZR', MZR, 'DZR', DZR, 'UnrelatedR', UnrelatedR, 'F', GroupF, ...
    'df', [GroupDF1, GroupDF2], 'p', GroupP, 'pMZDZ', pMZDZ, ...
    'pMZUnrelated', pMZUnrelated, 'pDZUnrelated', pDZUnrelated, ...
    'h2', h2, 'c2', c2, ...
    'SupportsHeritability', SupportsTopographicHeritability);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Results text

section_header('RESULTS TEXT')

ResultsText = cell(numel(PeakResults) + 1, 1);
for MeasureIdx = 1:numel(PeakResults)
    ResultsText{MeasureIdx} = peak_results_text(PeakResults(MeasureIdx));
end
ResultsText{end} = topography_results_text(TopographyResults);
FinalText = strjoin(ResultsText, sprintf('\n\n'));
fprintf('%s\n', FinalText)

save(fullfile(ResultsFolder, 'StatsNew_results.mat'), ...
    'PeakResults', 'TopographyResults', 'FinalText')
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

function print_icc(GroupName, Result)
fprintf('%s: ICC(1,1) = %s, 95%% CI %s, F(%s, %s) = %s, p %s, N = %s pairs.\n', ...
    GroupName, r_string(Result.ICC), ci_string(Result.CI), ...
    n_string(Result.df(1)), n_string(Result.df(2)), num_string(Result.F), ...
    p_relation_string(Result.p), n_string(Result.N))
end

function print_ace(Result)
ModelNames = {'ACE', 'AE', 'CE', 'E'};
for ModelIdx = 1:numel(ModelNames)
    Model = Result.Fits.(ModelNames{ModelIdx});
    fprintf('%s: -2LL = %s, k = %s, AIC = %s; A = %s, C = %s, E = %s.\n', ...
        Model.Name, num_string(Model.Deviance), n_string(Model.nParameters), ...
        num_string(Model.AIC), r_string(Model.Proportions(1)), ...
        r_string(Model.Proportions(2)), r_string(Model.Proportions(3)))
end
fprintf(['Reduced models versus ACE: remove C, chi2(%s) = %s, p %s; ' ...
    'remove A, chi2(%s) = %s, p %s; remove A and C, chi2(%s) = %s, p %s.\n'], ...
    n_string(Result.Tests.ACE_AE.df), num_string(Result.Tests.ACE_AE.LR), ...
    p_relation_string(Result.Tests.ACE_AE.p), ...
    n_string(Result.Tests.ACE_CE.df), num_string(Result.Tests.ACE_CE.LR), ...
    p_relation_string(Result.Tests.ACE_CE.p), ...
    n_string(Result.Tests.ACE_E.df), num_string(Result.Tests.ACE_E.LR), ...
    p_relation_string(Result.Tests.ACE_E.p))
fprintf('Selected %s. Removing A: chi2(%s) = %s, p %s.\n', ...
    Result.BestModel, n_string(Result.GeneticTest.df), ...
    num_string(Result.GeneticTest.LR), p_relation_string(Result.GeneticTest.p))
end

function Z = fisher_z(R)
R = min(max(R, -.999999), .999999);
Z = atanh(R);
end

function P = tukey_p(Tests, Group1, Group2)
TestRow = Tests(:, 1) == Group1 & Tests(:, 2) == Group2;
P = Tests(TestRow, 6);
end

function Text = peak_results_text(Result)
ACE = Result.ACE;
Components = ACE.BestFit.Proportions;
if Result.SupportsHeritability
    Conclusion = ['These results support a genetic contribution to ', Result.Name, '.'];
else
    Conclusion = ['These results do not provide clear evidence that ', Result.Name, ' is heritable.'];
end

Text = sprintf([ ...
    'For REM iota %s, MZ twins had ICC(1,1) = %s (95%% CI %s), ' ...
    'F(%s, %s) = %s, p %s, N = %s pairs; DZ twins had ICC(1,1) = %s ' ...
    '(95%% CI %s), F(%s, %s) = %s, p %s, N = %s pairs. The %s model ' ...
    'had the lowest AIC (%s; N = %s MZ and %s DZ pair rows), with ' ...
    'A = %s, C = %s, and E = %s. ' ...
    'Removing A gave chi2(%s) = %s, p %s (FDR-adjusted p %s). %s'], ...
    Result.Name, r_string(Result.MZICC.ICC), ci_string(Result.MZICC.CI), ...
    n_string(Result.MZICC.df(1)), n_string(Result.MZICC.df(2)), ...
    num_string(Result.MZICC.F), p_relation_string(Result.MZICC.p), ...
    n_string(Result.MZICC.N), r_string(Result.DZICC.ICC), ...
    ci_string(Result.DZICC.CI), n_string(Result.DZICC.df(1)), ...
    n_string(Result.DZICC.df(2)), num_string(Result.DZICC.F), ...
    p_relation_string(Result.DZICC.p), n_string(Result.DZICC.N), ...
    ACE.BestModel, num_string(ACE.BestFit.AIC), n_string(ACE.N(1)), ...
    n_string(ACE.N(2)), r_string(Components(1)), ...
    r_string(Components(2)), r_string(Components(3)), ...
    n_string(ACE.GeneticTest.df), num_string(ACE.GeneticTest.LR), ...
    p_relation_string(ACE.GeneticTest.p), ...
    p_relation_string(Result.GeneticP_FDR), Conclusion);
end

function Text = topography_results_text(Result)
if Result.SupportsHeritability
    Conclusion = 'The greater similarity in MZ than DZ twins supports heritability of REM iota topography.';
else
    Conclusion = 'REM iota topography was not significantly more similar in MZ than DZ twins.';
end

Text = sprintf([ ...
    'Custom-band REM iota topographic similarity was r = %s in MZ twins (N = %s pairs), ' ...
    'r = %s in DZ twins (N = %s pairs), and r = %s in unrelated participants ' ...
    '(N = %s pairs). The group effect was F(%s, %s) = %s, p %s. Tukey-corrected ' ...
    'comparisons gave p %s for MZ versus DZ, p %s for MZ versus unrelated, ' ...
    'and p %s for DZ versus unrelated. Falconer''s estimates were h2 = %s and ' ...
    'c2 = %s. %s'], ...
    r_string(Result.rMZ), n_string(numel(Result.MZR)), ...
    r_string(Result.rDZ), n_string(numel(Result.DZR)), ...
    r_string(Result.rUnrelated), n_string(numel(Result.UnrelatedR)), ...
    n_string(Result.df(1)), n_string(Result.df(2)), num_string(Result.F), ...
    p_relation_string(Result.p), p_relation_string(Result.pMZDZ), ...
    p_relation_string(Result.pMZUnrelated), p_relation_string(Result.pDZUnrelated), ...
    r_string(Result.h2), r_string(Result.c2), Conclusion);
end

function Text = yes_no(Value)
if Value; Text = 'yes'; else; Text = 'no'; end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% METHODS TEXT
%{
We assessed REM iota peak heritability as in Rusterholz et al. (2018).
Amplitude was set to zero when REM data were available but no peak was
detected; frequency and bandwidth included only pairs in which both twins
had a peak. ICC(1,1) was calculated separately for MZ and DZ twins. ACE,
AE, CE, and E models were fitted by maximum likelihood and compared by AIC
and likelihood-ratio tests. REM iota topography was calculated from each
participant's custom iota-frequency band and included only participants
with a detected peak. As in Markovic et al. (2018), spatial correlations
were Fisher-z transformed, MZ, DZ, and all non-related pairs were compared
by ANOVA with Tukey tests, and heritability was estimated as
h2=2(rMZ-rDZ). Age and sex were not included.
%}
