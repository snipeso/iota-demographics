function S = corr_fragment(r, p, N)
% Compose a Pearson correlation fragment: "R = .63, p < .001, N = 312".
% Drop the N field by passing [] or NaN.

arguments
    r (1,1) double
    p (1,1) double
    N = []
end

Parts = {['R = ', r_string(r)], ['p ', p_relation_string(p)]};
if ~isempty(N) && isfinite(N)
    Parts{end+1} = ['N = ', n_string(N)];
end
S = strjoin(Parts, ', ');
end
