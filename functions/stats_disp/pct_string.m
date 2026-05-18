function S = pct_string(Proportion, Decimals)
% Format a proportion in [0,1] as a percentage. Default 0 decimals.

arguments
    Proportion (1,1) double
    Decimals (1,1) double = 0
end

if ~isfinite(Proportion)
    S = 'NaN%';
    return
end

fmt = ['%.', num2str(Decimals), 'f'];
S = [num2str(100*Proportion, fmt), '%'];
end
