function out = bootstrap_within_diff(Vector1, Vector2, minDiff, nPerm)
% permChanceWithin  Permutation bootstrap for chance-level "within minDiff".
%
%   out = permChanceWithin(Vector1, Vector2, minDiff)
%   out = permChanceWithin(Vector1, Vector2, minDiff, nPerm)
%
% Computes the observed proportion of paired values within minDiff, then
% estimates the null distribution by permuting Vector2 to destroy pairing
% while preserving marginals.
%
% Output fields:
%   out.obsProp     observed proportion within minDiff
%   out.nullProps   [nPerm x 1] null proportions from permutations
%   out.chanceLevel mean(nullProps)
%   out.ci95        95% interval of null proportions
%   out.p_ge        one-sided p-value: P(null >= observed)
%   out.n           number of valid paired samples used
%   out.minDiff     minDiff used
%   out.nPerm       number of permutations used
% From GPT
arguments
    Vector1
    Vector2
    minDiff
    nPerm = 20000;
end


% Columnize
v1 = Vector1(:);
v2 = Vector2(:);

if numel(v1) ~= numel(v2)
    error('Vector1 and Vector2 must have the same number of elements.');
end
if ~isscalar(minDiff) || minDiff < 0
    error('minDiff must be a nonnegative scalar.');
end
if ~isscalar(nPerm) || nPerm < 1 || nPerm ~= round(nPerm)
    error('nPerm must be a positive integer scalar.');
end

% Valid paired samples only
valid = isfinite(v1) & isfinite(v2);
v1 = v1(valid);
v2 = v2(valid);
n = numel(v1);

if n == 0
    error('No valid paired samples after removing NaN/Inf.');
end

% Observed proportion
obsProp = mean(abs(v1 - v2) <= minDiff);

% Efficient permutation null:
% Generate permutation indices for v2 without building an n-by-nPerm matrix.
% For each permutation, apply randperm(n) and compute mean match.
nullProps = zeros(nPerm,1);

% Precompute v1 once; loop over permutations (fast enough; each randperm is O(n))
for b = 1:nPerm
    idx = randperm(n);
    nullProps(b) = mean(abs(v1 - v2(idx)) <= minDiff);
end

% Summaries
chanceLevel = mean(nullProps);
ci95 = prctile(nullProps, [2.5 97.5]);
p_ge = mean(nullProps >= obsProp); % one-sided: more congruent than chance

% Package
out = struct();
out.obsProp = obsProp;
out.nullProps = nullProps;
out.chanceLevel = chanceLevel;
out.ci95 = ci95;
out.p_ge = p_ge;
out.n = n;
out.minDiff = minDiff;
out.nPerm = nPerm;
end
