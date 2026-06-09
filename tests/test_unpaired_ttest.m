function test_unpaired_ttest()
Parameters = commonParameters();
StatsP = Parameters.Stats;

% --- structural ---
Data1 = [1; 2; 1; 2; 1];
Data2 = Data1 + 4;
S0 = unpaired_ttest(Data1, Data2, StatsP);
assert(S0.sig)
assert(S0.mean2 > S0.mean1)
assert(isequal(size(S0.N), [2 1]))
assert(strcmp(S0.StatID, 't_unpaired'))

% --- cross-check against MATLAB ttest2 (unequal-size groups) ---
A = [3; 5; 4; 6; 5; 7];      % Data1
B = [8; 9; 7; 10];           % Data2
S = unpaired_ttest(A, B, StatsP);
[~, p, ~, st] = ttest2(B, A, 'Vartype', StatsP.UnpairedVartype); % fn tests (Data2, Data1)
assert(abs(S.t - st.tstat) < 1e-9)
assert(abs(S.p - p) < 1e-9)
assert(S.df == st.df)

% N is [n(Data2); n(Data1)]
assert(isequal(S.N, [numel(B); numel(A)]))

% effect size = pooled-SD Cohen's d_s, checked against the formula
sp = sqrt(((numel(B)-1)*var(B) + (numel(A)-1)*var(A)) / (numel(B)+numel(A)-2));
assert(abs(S.d - (mean(B) - mean(A))/sp) < 1e-12)
assert(abs(S.d - S.cohenD) < 1e-15)
end
