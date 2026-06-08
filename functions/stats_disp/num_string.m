function S = num_string(Value, Decimals)
% Format any signed, unbounded number (t, chi-squared, z, odds ratio, mean
% difference, ...) to a fixed number of decimals, sign preserved.
% Defaults to 2 decimals. Returns 'NaN' for non-finite input.

arguments
    Value (1,1) double
    Decimals (1,1) double = 2
end

if ~isfinite(Value)
    S = 'NaN';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
S = num2str(Value, fmt);
end
