function Stats = unpaired_ttest(Data1, Data2, StatsP)
% Unpaired t-tests with FDR correction across columns.

[~, p, CI, StatsRaw] = run_unpaired_ttests(Data2, Data1);
[P_FDR, Sig, CritP] = fdr_matrix(p, StatsP);
[D, N] = cohenD(Data2, Data1, false);

Stats.t = reshape([StatsRaw.tstat], [], 1);
Stats.p = p(:);
Stats.p_fdr = P_FDR(:);
Stats.crit_p = CritP;
Stats.sig = logical(Sig(:));
Stats.df = reshape([StatsRaw.df], [], 1);
Stats.N = N;
Stats.CI = CI';
Stats.mean1 = mean(Data1, 1, 'omitnan')';
Stats.std1 = std(Data1, 0, 1, 'omitnan')';
Stats.mean2 = mean(Data2, 1, 'omitnan')';
Stats.std2 = std(Data2, 0, 1, 'omitnan')';
Stats.cohenD = D(:);
end


function [H, P, CI, StatsRaw] = run_unpaired_ttests(Data1, Data2)
nCols = size(Data1, 2);

H = false(1, nCols);
P = nan(1, nCols);
CI = nan(2, nCols);
StatsRaw = struct( ...
    'tstat', num2cell(nan(1, nCols)), ...
    'df', num2cell(nan(1, nCols)), ...
    'sd', num2cell(nan(1, nCols)));

for ColIdx = 1:nCols
    X = Data1(:, ColIdx);
    Y = Data2(:, ColIdx);
    X = X(~isnan(X));
    Y = Y(~isnan(Y));

    if numel(X) < 2 || numel(Y) < 2
        continue
    end

    [H(ColIdx), P(ColIdx), CI(:, ColIdx), StatsRaw(ColIdx)] = ttest2(X, Y);
end
end
