function test_unpaired_ttest()
Parameters = commonParameters();
StatsP = Parameters.Stats;

Data1 = [1 2 1 2; 2 3 2 3; 1 2 1 2; 2 3 2 3; 1 2 1 2];
Data2 = Data1 + 4;
Stats = unpaired_ttest(Data1, Data2, StatsP);

assert(isequal(size(Stats.p), [4 1]))
assert(all(Stats.sig))
assert(all(Stats.mean2 > Stats.mean1))
assert(isequal(size(Stats.N), [2 4]))
end
