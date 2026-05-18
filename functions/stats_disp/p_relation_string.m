function S = p_relation_string(p)
% Format a p-value with its leading relation symbol: "< .001" or "= .045".
% Useful when composing fragments like "p < .001" / "p = .045".

if ~isfinite(p)
    S = '= NaN';
    return
end

if p < .001
    S = '< .001';
else
    S = ['= ', p_string(p)];
end
end
