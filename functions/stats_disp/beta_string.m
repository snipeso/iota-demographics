function S = beta_string(Value)
% Format a regression coefficient (beta) to 3 significant figures, so it
% stays informative whether it is tiny (e.g. 1.23e-5) or large. Scientific
% notation is used ONLY when it is strictly SHORTER than the plain
% fixed-point form; otherwise the plain form wins (so e.g. 0.123 stays
% '0.123', not '1.23e-1'). Returns 'NaN' for non-finite input, '0' for zero.
%
% The length comparison counts the plain form in full -- every character it
% would actually print, INCLUDING its leading '0' and the decimal point. So
% '0.00123' counts as 7 characters (not 3): it ties '1.23e-3' (also 7) and,
% not being strictly shorter, scientific loses and it stays '0.00123'. One
% order smaller, 0.000123 -> '1.23e-4' (7) beats '0.000123' (8).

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

% Scientific candidate: %.2e is always 3 significant figures. Reuse its
% exponent (which already accounts for mantissa rounding, e.g. 9.999 -> e+01)
% to set the plain form's decimals, then compact it for display (drop the '+'
% sign and any leading zeros): 1.23e-04 -> 1.23e-4.
SciRaw   = sprintf('%.2e', Value);
Exponent = str2double(extractAfter(SciRaw, 'e'));
Sci      = regexprep(SciRaw, 'e([+-])0*(\d)', 'e$1$2');
Sci      = strrep(Sci, 'e+', 'e');

% Plain fixed-point candidate, also 3 significant figures.
Decimals = max(0, 2 - Exponent);
Plain    = sprintf(['%.', num2str(Decimals), 'f'], Value);

% Use scientific only when strictly shorter than the FULL plain string;
% strlength counts every character, so the leading '0' and the '.' are
% included in the plain form's length.
if strlength(Sci) < strlength(Plain)
    S = Sci;
else
    S = Plain;
end
end
