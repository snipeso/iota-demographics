function Stats = unpaired_ttest(Data1, Data2, StatsP)
% Unpaired t-test with Cohen's d and per-group descriptives.

Data1 = Data1(~isnan(Data1));
Data2 = Data2(~isnan(Data2));

if numel(Data1) < 2 || numel(Data2) < 2
    Stats = struct('StatID', 't_unpaired', 't', NaN, 'p', NaN, 'sig', false, 'df', NaN, ...
        'N', [NaN; NaN], 'CI', [NaN; NaN], ...
        'mean1', NaN, 'std1', NaN, 'mean2', NaN, 'std2', NaN, 'cohenD', NaN, 'd', NaN);
    return
end

[H, p, CI, StatsRaw] = ttest2(Data2, Data1, 'Vartype', StatsP.UnpairedVartype);
[D, N] = cohenD(Data2, Data1, false);

Stats.StatID = 't_unpaired';
Stats.t = StatsRaw.tstat;
Stats.p = p;
Stats.sig = logical(H);
Stats.df = StatsRaw.df;
Stats.N = N;
Stats.CI = CI;
Stats.mean1 = mean(Data1);
Stats.std1 = std(Data1);
Stats.mean2 = mean(Data2);
Stats.std2 = std(Data2);
Stats.cohenD = D;
Stats.d = D; % canonical effect-size field read by stat_fragment
end
