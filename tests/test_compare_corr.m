function test_compare_corr()
% Cross-checks the two correlation-comparison tests and their StatIDs.

% ----- Fisher's z for two independent correlations -----
% equal correlations -> z = 0, two-sided p = 1
RF0 = compare_corr_fisher(0.5, 50, 0.5, 50);
assert(strcmp(RF0.StatID, 'z_fisher'))
assert(abs(RF0.z) < 1e-12)
assert(abs(RF0.p - 1) < 1e-9)

% known value: z = (atanh(r1) - atanh(r2)) / sqrt(1/(n1-3) + 1/(n2-3))
r1 = 0.5; n1 = 53; r2 = 0.3; n2 = 53;
RF = compare_corr_fisher(r1, n1, r2, n2);
zExpected = (atanh(r1) - atanh(r2)) / sqrt(1/(n1-3) + 1/(n2-3));
assert(abs(RF.z - zExpected) < 1e-9)
assert(abs(RF.delta_r - (r1 - r2)) < 1e-12)

% ----- Steiger's z for two dependent correlations -----
% equal correlations -> z = 0
RS0 = compare_corr_steiger(0.4, 0.4, 0.2, 60);
assert(strcmp(RS0.StatID, 'z_steiger'))
assert(abs(RS0.z) < 1e-12)
assert(abs(RS0.p - 1) < 1e-9)

% r12 > r13 -> positive z; r12 < r13 -> negative z; antisymmetric
RSpos = compare_corr_steiger(0.6, 0.3, 0.2, 60);
RSneg = compare_corr_steiger(0.3, 0.6, 0.2, 60);
assert(RSpos.z > 0)
assert(RSneg.z < 0)
assert(abs(RSpos.z + RSneg.z) < 1e-9)
assert(abs(RSpos.delta_r - 0.3) < 1e-12)
end
