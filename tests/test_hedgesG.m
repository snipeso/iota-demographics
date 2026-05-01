function test_hedgesG()
Parameters = commonParameters();
StatsP = Parameters.Stats;

Data1 = [1 3; 2 4; 3 5; 4 6; 5 7];
Data2 = Data1 + 1;
Stats2D = hedgesG(Data1, Data2, StatsP);

assert(isequal(size(Stats2D.hedgesg), [2 1]))
assert(all(isfinite(Stats2D.hedgesg)))

Baseline = [1 2 3 4; 2 3 4 5; 3 4 5 6; 4 5 6 7; 5 6 7 8];
Timecourse = cat(3, Baseline + 1, Baseline + 2);
Timecourse = permute(Timecourse, [1 3 2]);
Stats3D = hedgesG(Baseline, Timecourse, StatsP);

assert(isequal(size(Stats3D.hedgesg), [2 4]))
assert(all(isfinite(Stats3D.hedgesg(:))))
end
