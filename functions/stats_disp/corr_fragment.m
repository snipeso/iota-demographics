function S = corr_fragment(r, p, N, NLabel)
% Compose a Pearson correlation fragment: "r = .63, p < .001, Np = 312".
% NLabel is 'Np' for participants (default), 'Nr' for recordings, or another unit.
% Drop the N field by passing [] or NaN.
%
% Pearson's sample correlation is conventionally labelled with lowercase r.

arguments
    r (1,1) double
    p (1,1) double
    N = []
    NLabel (1,:) char = 'Np'
end

Parts = {['r = ', r_string(r)], ['p ', p_relation_string(p)]};
if ~isempty(N) && isfinite(N)
    Parts{end+1} = [NLabel, ' = ', n_string(N)];
end
S = strjoin(Parts, ', ');
end
