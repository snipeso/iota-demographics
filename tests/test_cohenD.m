function test_cohenD()
% Cross-checks cohenD against the textbook formulas for the two forms used in
% this project: unpaired Cohen's d_s (pooled SD) and paired Cohen's d_z.

% --- unpaired Cohen's d_s against the pooled-SD formula ---
A = [1; 2; 3; 4; 5];
B = [3; 4; 5; 6; 7];
[dUnp, nUnp] = cohenD(A, B, false);          % (mean(A) - mean(B)) / s_pooled
sp = sqrt(((numel(A)-1)*var(A) + (numel(B)-1)*var(B)) / (numel(A)+numel(B)-2));
assert(abs(dUnp - (mean(A) - mean(B))/sp) < 1e-12)
assert(abs(dUnp - (-1.264911)) < 1e-5)
assert(isequal(nUnp, [5; 5]))
% sign flips with argument order
assert(abs(cohenD(B, A, false) + dUnp) < 1e-12)

% --- paired Cohen's d_z against mean(diff)/std(diff) ---
P1 = [2; 4; 6; 8];
P2 = [1; 2; 3; 4];
[dPair, nPair] = cohenD(P1, P2, true);        % mean(P1 - P2) / std(P1 - P2)
d = P1 - P2;
assert(abs(dPair - mean(d)/std(d)) < 1e-12)
assert(abs(dPair - 1.936492) < 1e-5)
assert(isequal(nPair, 4))

% --- NaN handling: paired drops incomplete pairs ---
[dNan, nNan] = cohenD([1; 3; NaN; 7], [1; 2; NaN; 4], true); % valid pairs: rows 1,2,4
assert(nNan == 3)
assert(isfinite(dNan))

% --- too few observations -> NaN ---
assert(isnan(cohenD(1, [2; 3], false)))
end
