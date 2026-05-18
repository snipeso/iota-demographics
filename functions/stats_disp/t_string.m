function S = t_string(t, Decimals)
% Format a t statistic (or any unbounded number) with sign preserved.
% Defaults to 2 decimals.

arguments
    t (1,1) double
    Decimals (1,1) double = 2
end

if ~isfinite(t)
    S = 'NaN';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
S = num2str(t, fmt);
end
