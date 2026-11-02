function Result = compare_corr_steiger(r12, r13, r23, n, Tail, Alpha, NLabel)
%COMPARE_CORR_STEIGER Compare two dependent correlations sharing a variable.
% Result = compare_corr_steiger(r12, r13, r23, n)
% Result = compare_corr_steiger(r12, r13, r23, n, Tail, Alpha, NLabel)
%
% Tests H0: rho12 = rho13 when both correlations are computed on the
% same sample (Steiger, 1980, "Tests for comparing elements of a
% correlation matrix"). Variables 1, 2, 3 share observations; 2 and 3 are
% the two competitors; 1 is the common variable.
%
% Use this (not Fisher's z) when r1 and r2 come from the same recordings.
% Example: comparing the correlation between REM-bout duration (var 1)
% and iota power (var 2) vs the correlation between REM-bout duration
% and beta power (var 3), across the same set of REM bouts.
%
% Inputs
%   r12, r13 : the two correlations to compare (both involve variable 1)
%   r23      : correlation between variables 2 and 3 (the competitors)
%   n        : common sample size
%   Tail     : 'both' (default), 'right', or 'left'. 'right' tests r12 > r13.
%   Alpha    : significance level (default 0.05)
%   NLabel   : printed count unit, e.g. 'Np', 'Nr', or 'cycles' (default 'observations')
%
% Output
%   Result : struct with z, p, delta_r, etc.
%
% Implements Steiger's z2* (the modified-Z test), which has better
% small-sample behaviour than the original Hotelling t.
%   Steiger, J. H. (1980). Psychological Bulletin, 87(2), 245-251.

arguments
    r12 (1,1) double {mustBeFinite, mustBeGreaterThan(r12, -1), mustBeLessThan(r12, 1)}
    r13 (1,1) double {mustBeFinite, mustBeGreaterThan(r13, -1), mustBeLessThan(r13, 1)}
    r23 (1,1) double {mustBeFinite, mustBeGreaterThan(r23, -1), mustBeLessThan(r23, 1)}
    n   (1,1) double {mustBeFinite, mustBeInteger, mustBeGreaterThan(n, 3)}
    Tail (1,:) char {mustBeMember(Tail, {'right', 'left', 'both'})} = 'both'
    Alpha (1,1) double {mustBeFinite, mustBePositive, mustBeLessThan(Alpha, 1)} = 0.05
    NLabel (1,:) char = 'observations'
end

z12 = atanh(r12);
z13 = atanh(r13);

rMean = (r12 + r13) / 2;
% c is the covariance between Fisher-transformed correlations under H0.
c = (r23 * (1 - 2*rMean^2) - 0.5 * rMean^2 * (1 - 2*rMean^2 - r23^2)) / ...
    (1 - rMean^2)^2;

SE = sqrt(2 * (1 - c) / (n - 3));
z = (z12 - z13) / SE;

pRight = 1 - normcdf(z);
pLeft  = normcdf(z);
pBoth  = 2 * (1 - normcdf(abs(z)));

switch Tail
    case 'right'; p = pRight; alternative = 'r12 > r13';
    case 'left';  p = pLeft;  alternative = 'r12 < r13';
    case 'both';  p = pBoth;  alternative = 'r12 ~= r13'; %CLAUDETODO remove this alternative stuff, its just confusing. never allow for any tail but both
end

Result = struct( ...
    'StatID', 'z_steiger', ...
    'r12', r12, 'r13', r13, 'r23', r23, 'n', n, ...
    'delta_r', r12 - r13, 'z12', z12, 'z13', z13, 'c', c, 'SE', SE, ...
    'z', z, 'p', p, ...
    'p_right', pRight, 'p_left', pLeft, 'p_both', pBoth, ...
    'alpha', Alpha, 'tail', Tail, 'alternative', alternative, ...
    'is_significant', p < Alpha);

fprintf('Steiger''s z (dependent r): r12 = %.3f, r13 = %.3f, r23 = %.3f, %s = %d\n', r12, r13, r23, NLabel, n);
fprintf('  z = %.3f, p = %.4g  (%s)\n', z, p, alternative);
end
