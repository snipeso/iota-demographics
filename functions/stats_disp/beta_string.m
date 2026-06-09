function S = beta_string(Value)
% Format a regression coefficient (beta) to 3 significant figures, so it
% stays informative whether it is tiny (e.g. 1.23e-5) or large. Scientific
% notation is used only when it is strictly SHORTER than the plain
% fixed-point form; otherwise the plain form wins (so e.g. 0.123 stays
% '0.123', not '1.23e-1'). Returns 'NaN' for non-finite input.

arguments
    Value (1,1) double
end

if ~isfinite(Value)
    S = 'NaN';
    return
end
if Value == 0
    S = '0';
    return
end

% Scientific candidate: %.2e is always 3 significant figures. Compact the
% exponent (drop the '+' sign and leading zeros): 1.23e-04 -> 1.23e-4.
Sci = sprintf('%.2e', Value);
Sci = regexprep(Sci, 'e([+-])0*(\d)', 'e$1$2');
Sci = strrep(Sci, 'e+', 'e');

% Plain fixed-point candidate, also 3 significant figures.
Order    = floor(log10(abs(Value)));
Decimals = max(0, 2 - Order);
Plain    = sprintf(['%.', num2str(Decimals), 'f'], Value);

if strlength(Sci) < strlength(Plain)
    S = Sci;
else
    S = Plain;
end
end
