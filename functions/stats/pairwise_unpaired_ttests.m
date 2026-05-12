function Stats = pairwise_unpaired_ttests(DataCells, StatsP)
% Run an unpaired t-test for every unordered pair of groups in DataCells and
% return the results as a struct with N x N p-value / t-statistic matrices,
% suitable for chART.plot.paired_significance_stars.
arguments
    DataCells cell
    StatsP struct
end

nGroups = numel(DataCells);
P = nan(nGroups);
T = nan(nGroups);

for ii = 1:nGroups-1
    for jj = ii+1:nGroups
        Xi = DataCells{ii}(:);
        Xj = DataCells{jj}(:);
        Xi = Xi(~isnan(Xi));
        Xj = Xj(~isnan(Xj));
        if numel(Xi) < 2 || numel(Xj) < 2; continue; end

        Pair = unpaired_ttest(Xi, Xj, StatsP);
        P(ii, jj) = Pair.p(1);
        P(jj, ii) = Pair.p(1);
        T(ii, jj) = Pair.t(1);
        T(jj, ii) = Pair.t(1);
    end
end

Stats.p = P;
Stats.t = T;
end
