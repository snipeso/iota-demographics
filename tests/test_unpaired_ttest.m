function test_unpaired_ttest()
Parameters = commonParameters();
StatsP = Parameters.Stats;

Data1 = [1; 2; 1; 2; 1];
Data2 = Data1 + 4;
Stats = unpaired_ttest(Data1, Data2, StatsP);

assert(Stats.sig)
assert(Stats.mean2 > Stats.mean1)
assert(isequal(size(Stats.N), [2 1]))
end
