function S = ci_string(CI, Decimals, StripLeadingZero)
% Format a confidence interval [low, high] as "[lo, hi]". Default 2
% decimals; if StripLeadingZero is true (default), formats like ".45".

arguments
    CI (1,2) double
    Decimals (1,1) double = 2
    StripLeadingZero (1,1) logical = true
end

if any(~isfinite(CI))
    S = '[NaN, NaN]';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
Lo = num2str(CI(1), fmt);
Hi = num2str(CI(2), fmt);
if StripLeadingZero
    Lo = replace(Lo, '0.', '.');
    Hi = replace(Hi, '0.', '.');
end
S = ['[', Lo, ', ', Hi, ']'];
end
