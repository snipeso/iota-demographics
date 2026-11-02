function Result = compare_corr_fisher(r1, n1, r2, n2, Tail, Alpha, NLabel)
%COMPARE_CORR_FISHER Compare two independent correlations with Fisher's z.
% Result = compare_corr_fisher(r1, n1, r2, n2)
% Result = compare_corr_fisher(r1, n1, r2, n2, Tail, Alpha, NLabel)
%
% Inputs
% r1, r2 : Pearson correlation coefficients from independent samples
% n1, n2 : sample sizes used to estimate r1 and r2
% Tail   : 'both' (default), 'right', or 'left'
%          'right' tests H1: r1 > r2
%          'left'  tests H1: r1 < r2
%          'both'  tests H1: r1 ~= r2
% Alpha  : significance level (default 0.05)
% NLabel : printed count unit, e.g. 'Np', 'Nr', or 'twin pairs' (default 'observations')
%
% Output
% Result : struct with Fisher z values, test statistic, p-value, and decision
%
% The test uses Fisher's r-to-z transform for two independent correlations:
% z = (atanh(r1) - atanh(r2)) / sqrt(1/(n1-3) + 1/(n2-3))
%
% This function is only valid for independent correlations. If both
% correlations come from the same sample, a different test is required.
%
% Sources:
% Cohen, J., & Cohen, P. (1983). Applied Multiple Regression/Correlation
% Analysis for the Behavioral Sciences.
% https://www.quantpsy.org/corrtest/corrtest.htm
% https://www.psychometrica.de/correlation.html

arguments
    r1 (1,1) double {mustBeFinite, mustBeGreaterThan(r1, -1), mustBeLessThan(r1, 1)}
    n1 (1,1) double {mustBeFinite, mustBeInteger, mustBeGreaterThan(n1, 3)}
    r2 (1,1) double {mustBeFinite, mustBeGreaterThan(r2, -1), mustBeLessThan(r2, 1)}
    n2 (1,1) double {mustBeFinite, mustBeInteger, mustBeGreaterThan(n2, 3)}
    Tail (1,:) char {mustBeMember(Tail, {'right', 'left', 'both'})} = 'both'
    Alpha (1,1) double {mustBeFinite, mustBePositive, mustBeLessThan(Alpha, 1)} = 0.05
    NLabel (1,:) char = 'observations'
end

z1 = atanh(r1);
z2 = atanh(r2);
SE = sqrt(1 / (n1 - 3) + 1 / (n2 - 3));
z = (z1 - z2) / SE;

pRight = 1 - normcdf(z);
pLeft = normcdf(z);
pBoth = 2 * (1 - normcdf(abs(z)));

switch Tail
    case 'right'
        pValue = pRight;
        alternative = 'r1 > r2';
    case 'left'
        pValue = pLeft;
        alternative = 'r1 < r2';
    case 'both'
        pValue = pBoth;
        alternative = 'r1 ~= r2';
end

Result = struct();
Result.StatID = 'z_fisher';
Result.r1 = r1;
Result.n1 = n1;
Result.r2 = r2;
Result.n2 = n2;
Result.delta_r = r1 - r2;
Result.z1 = z1;
Result.z2 = z2;
Result.SE = SE;
Result.z = z;
Result.p = pValue;
Result.p_right = pRight;
Result.p_left = pLeft;
Result.p_both = pBoth;
Result.alpha = Alpha;
Result.tail = Tail;
Result.alternative = alternative;
Result.is_significant = pValue < Alpha;
Result.r1_larger = r1 > r2;
Result.summary = sprintf('Fisher z test: z = %.4f, p = %.4g (%s)', z, pValue, alternative);

fprintf('r1 = %.4f (%s = %d)\n', r1, NLabel, n1);
fprintf('r2 = %.4f (%s = %d)\n', r2, NLabel, n2);
fprintf('Difference in r: %.4f\n', Result.delta_r);
fprintf('Fisher z statistic: %.4f\n', z);
fprintf('One-sided p (r1 > r2): %.4g\n', pRight);
fprintf('One-sided p (r1 < r2): %.4g\n', pLeft);
fprintf('Two-sided p: %.4g\n', pBoth);
fprintf('Selected p-value: %.4g\n', pValue);

if Result.is_significant
    fprintf('Reject H0 at alpha = %.3f: %s\n', Alpha, alternative);
else
    fprintf('Fail to reject H0 at alpha = %.3f: %s\n', Alpha, alternative);
end
