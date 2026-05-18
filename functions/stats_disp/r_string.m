function S = r_string(r, Decimals)
% Format a correlation coefficient (or any value bounded by [-1,1]) with
% no leading zero, preserving sign. Defaults to 2 decimal places.
%
% Example: r_string(0.628) -> ".63"
%          r_string(-0.05) -> "-.05"

arguments
    r (1,1) double
    Decimals (1,1) double = 2
end

if ~isfinite(r)
    S = 'NaN';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
Raw = num2str(r, fmt);
S = replace(Raw, '0.', '.');
end
