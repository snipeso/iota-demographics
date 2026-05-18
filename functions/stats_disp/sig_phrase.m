function S = sig_phrase(p, Alpha)
% Returns "was statistically significant" or "was not statistically
% significant" based on whether p < Alpha (default .05).

arguments
    p (1,1) double
    Alpha (1,1) double = 0.05
end

if ~isfinite(p)
    S = 'could not be tested';
elseif p < Alpha
    S = 'was statistically significant';
else
    S = 'was not statistically significant';
end
end
