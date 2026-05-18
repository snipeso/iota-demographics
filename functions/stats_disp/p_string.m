function S = p_string(p)
% Format a p-value as a string in APA-ish style.
% Returns "<.001" when p < .001, otherwise three decimals with the leading
% zero stripped (e.g. ".045", ".500"). NaN/empty -> "NaN".
%
% Example: p_string(0.0234) -> ".023"

if ~isfinite(p)
    S = 'NaN';
    return
end

if p < .001
    S = '<.001';
else
    S = extractAfter(num2str(p, '%.3f'), '.');
    S = ['.', S];
end
end
