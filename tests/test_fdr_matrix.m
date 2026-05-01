function test_fdr_matrix()
Parameters = commonParameters();
StatsP = Parameters.Stats;

PValues = [0.001 0.02 nan; 0.04 0.2 0.8];
[FDR, H, CritP] = fdr_matrix(PValues, StatsP);

assert(isequal(size(FDR), size(PValues)))
assert(isequal(size(H), size(PValues)))
assert(isnan(FDR(1, 3)))
assert(isnan(H(1, 3)))
assert(isfinite(CritP))
assert(H(1, 1) == 1)
end
