function S = d_string(d, Decimals)
% Format a standardized effect size (Cohen's d, Hedges' g, etc.) with
% no leading zero if |d| < 1, preserving sign. Defaults to 2 decimals.
%
% Example: d_string(0.18) -> ".18"
%          d_string(-1.51) -> "-1.51"

arguments
    d (1,1) double
    Decimals (1,1) double = 2
end

if ~isfinite(d)
    S = 'NaN';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
Raw = num2str(d, fmt);
if abs(d) < 1
    S = replace(Raw, '0.', '.');
else
    S = Raw;
end
end
