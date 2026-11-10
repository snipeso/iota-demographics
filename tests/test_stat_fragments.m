function test_stat_fragments()
% The fragment composers that turn stats structs/models into reported strings.

% ----- stat_fragment: one fixed set of fields per StatID -----
TP = struct('StatID', 't_paired', 't', 3.2059, 'p', 0.0007, 'd', 0.42, 'N', 312);
assert(strcmp(stat_fragment(TP), 't_paired = 3.21, p < .001, d = .42, N = 312'))

% unpaired: per-group N vector is not shown inside the fragment
TU = struct('StatID', 't_unpaired', 't', 2.1, 'p', 0.037, 'd', 0.31, 'N', [10; 12]);
assert(strcmp(stat_fragment(TU), 't_unpaired = 2.10, p = .037, d = .31'))

% p override (e.g. FDR-corrected) replaces the displayed p
assert(strcmp(stat_fragment(TP, 'p', 0.0005), 't_paired = 3.21, p < .001, d = .42, N = 312'))
TPraw = struct('StatID', 't_paired', 't', 2.0, 'p', 0.5, 'd', 0.1, 'N', 50);
assert(strcmp(stat_fragment(TPraw, 'p', 0.02), 't_paired = 2.00, p = .020, d = .10, N = 50'))

% df is appended only when explicitly passed
TUdf = struct('StatID', 't_unpaired', 't', 2.5, 'p', 0.02, 'd', 0.3, 'N', [5; 6]);
assert(strcmp(stat_fragment(TUdf, 'df', 9), 't_unpaired = 2.50, p = .020, d = .30, df = 9'))

% z-family
ZS = struct('StatID', 'z_steiger', 'z', 2.34, 'p', 0.019);
assert(strcmp(stat_fragment(ZS), 'z_steiger = 2.34, p = .019'))
ZF = struct('StatID', 'z_fisher', 'z', 1.98, 'p', 0.048);
assert(strcmp(stat_fragment(ZF), 'z_fisher = 1.98, p = .048'))

% errors on unknown / missing StatID
assert(threw(@() stat_fragment(struct('StatID', 'bogus', 'p', 0.5))))
assert(threw(@() stat_fragment(struct('t', 1, 'p', 0.5))))

% ----- corr_fragment -----
assert(strcmp(corr_fragment(0.628, 0.0003, 312), 'r = .63, p < .001, N = 312'))
assert(strcmp(corr_fragment(0.5, 0.04), 'r = .50, p = .040'))
assert(strcmp(corr_fragment(0.628, 0.0003, 312, 'recordings'), 'r = .63, p < .001, recordings = 312'))
assert(strcmp(corr_fragment(0.628, 0.0003, 312, 'cycles'), 'r = .63, p < .001, cycles = 312'))
assert(strcmp(corr_fragment(0.628, 0.0003, 75, 'twin pairs'), 'r = .63, p < .001, twin pairs = 75'))
assert(strcmp(stat_fragment(TP, 'NLabel', '', 'df', 311), 't_paired = 3.21, p < .001, d = .42, df = 311'))

% Paired-session bootstrap counts participants, with an explicit override.
Boot = struct('obsProp', 0.86, 'chanceLevel', 0.13, 'minDiff', 2, ...
    'ci95', [0.10, 0.17], 'p_ge', 0.0003, 'n', 75);
assert(endsWith(bootstrap_within_fragment(Boot), ', N = 75'))
assert(endsWith(bootstrap_within_fragment(Boot, 'participant pairs'), ', participant pairs = 75'))

% Correlation comparison diagnostics must preserve the caller's count unit.
FisherText = evalc('compare_corr_fisher(0.5, 50, 0.3, 60, ''both'', 0.05, ''twin pairs'');');
assert(contains(FisherText, 'twin pairs = 50') && contains(FisherText, 'twin pairs = 60'))
SteigerText = evalc('compare_corr_steiger(0.5, 0.3, 0.2, 100, ''both'', 0.05, ''cycles'');');
assert(contains(SteigerText, 'cycles = 100'))

% ----- icc_fragment -----
assert(strcmp(icc_fragment(0.93, [0.90 0.95], 0.0001), 'ICC = .93 [.90, .95], p < .001'))

% ----- sig_phrase -----
assert(strcmp(sig_phrase(0.01), 'was statistically significant'))
assert(strcmp(sig_phrase(0.2), 'was not statistically significant'))
assert(strcmp(sig_phrase(NaN), 'could not be tested'))

% ----- lme_term_fragment (fake model with a Coefficients table) -----
Model = fake_model({'(Intercept)'; 'Age'}, [1.5; -0.7], [3.0; -2.13], [0.002; 0.034], [100; 491]);
assert(strcmp(lme_term_fragment(Model, 'Age'), 'beta = -0.700, t = -2.13, p = .034, df = 491'))
assert(strcmp(lme_term_fragment(Model, 'NotThere'), '(NotThere not in model)'))
end


function tf = threw(Fcn)
tf = false;
try
    Fcn();
catch
    tf = true;
end
end


function M = fake_model(Names, Beta, T, P, DF)
M.Coefficients = table(Names(:), Beta(:), T(:), P(:), DF(:), ...
    'VariableNames', {'Name', 'Estimate', 'tStat', 'pValue', 'DF'});
end
