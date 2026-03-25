function Stats = unpaired_ttest(Data1, Data2, StatsP)
% Unpaired t-tests with FDR correction across columns.

[~, p, CI, StatsRaw] = ttest2(Data2, Data1);
[P_FDR, Sig, CritP] = fdr_matrix(p, StatsP);
[D, N] = cohenD(Data2, Data1, false);

Stats.t = StatsRaw.tstat(:);
Stats.p = p(:);
Stats.p_fdr = P_FDR(:);
Stats.crit_p = CritP;
Stats.sig = logical(Sig(:));
Stats.df = StatsRaw.df(:);
Stats.N = N;
Stats.CI = CI';
Stats.mean1 = mean(Data1, 1, 'omitnan')';
Stats.std1 = std(Data1, 0, 1, 'omitnan')';
Stats.mean2 = mean(Data2, 1, 'omitnan')';
Stats.std2 = std(Data2, 0, 1, 'omitnan')';
Stats.cohenD = D(:);
end
