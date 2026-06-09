function test_paired_ttest()
Parameters = commonParameters();
StatsP = Parameters.Stats;

% --- structural: multi-column (case C) and 3D (case D) ---
Data1 = repmat((1:5)', 1, 4);
Data2 = Data1 + 2;
Stats2D = paired_ttest(Data1, Data2, StatsP);
assert(isequal(size(Stats2D.p), [4 1]))
assert(all(Stats2D.mean_diff > 0))
assert(all(Stats2D.sig))
assert(strcmp(Stats2D.StatID, 't_paired'))

Reference = repmat((1:6)', 1, 5);
Comparison = nan(6, 2, 5);
Comparison(:, 1, :) = reshape(Reference + 2, 6, 1, 5);
Comparison(:, 2, :) = reshape(Reference, 6, 1, 5);
Stats3D = paired_ttest(Reference, Comparison, StatsP);
assert(isequal(size(Stats3D.p), [2 5]))
assert(all(Stats3D.sig(1, :)))
assert(strcmp(Stats3D.StatID, 't_paired'))

% --- cross-check a single paired comparison against MATLAB ttest ---
A = [1; 2; 3; 4; 5; 6];
B = [2; 1; 5; 3; 8; 7];
S = paired_ttest(A, B, StatsP);          % case C, single column
[~, p, ~, st] = ttest(B - A);            % paired_ttest tests Data2 - Data1
assert(abs(S.t - st.tstat) < 1e-9)
assert(abs(S.p - p) < 1e-9)
assert(S.df == st.df)
assert(S.N == 6)

% effect size is the basic paired Cohen's d (d_z), sign matching t
assert(abs(S.d - cohenD(B, A, true)) < 1e-12)
assert(sign(S.d) == sign(S.t))
end
