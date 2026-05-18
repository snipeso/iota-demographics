function S = n_string(n)
% Format a sample size or count as an integer string.

if ~isfinite(n)
    S = 'NaN';
    return
end

S = num2str(round(n));
end
