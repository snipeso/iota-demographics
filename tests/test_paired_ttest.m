function test_paired_ttest()
Parameters = commonParameters();
StatsP = Parameters.Stats;

Data1 = repmat((1:5)', 1, 4);
Data2 = Data1 + 2;
Stats2D = paired_ttest(Data1, Data2, StatsP);

assert(isequal(size(Stats2D.p), [4 1]))
assert(all(Stats2D.mean_diff > 0))
assert(all(Stats2D.sig))

Reference = repmat((1:6)', 1, 5);
Comparison = nan(6, 2, 5);
Comparison(:, 1, :) = reshape(Reference + 2, 6, 1, 5);
Comparison(:, 2, :) = reshape(Reference, 6, 1, 5);
Stats3D = paired_ttest(Reference, Comparison, StatsP);

assert(isequal(size(Stats3D.p), [2 5]))
assert(all(Stats3D.sig(1, :)))
end
