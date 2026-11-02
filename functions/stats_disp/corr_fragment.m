function S = corr_fragment(r, p, N, NLabel)
% Compose a Pearson correlation fragment: "R = .63, p < .001, Np = 312".
% NLabel is 'Np' for participants (default), 'Nr' for recordings, or another unit.
% Drop the N field by passing [] or NaN.
%
% The statistic is labelled with a plain "R" because Pearson's r is the only
% correlation used in this project. If a second kind of correlation is ever
% added (e.g. Spearman), give each a distinct id here -- "R_spearman" vs a
% Pearson "R" -- so the test stays inferable from the printed text, mirroring
% the t_paired / t_unpaired / z_steiger / z_fisher ids used in stat_fragment.

arguments
    r (1,1) double
    p (1,1) double
    N = []
    NLabel (1,:) char = 'Np'
end

Parts = {['R = ', r_string(r)], ['p ', p_relation_string(p)]};
if ~isempty(N) && isfinite(N)
    Parts{end+1} = [NLabel, ' = ', n_string(N)];
end
S = strjoin(Parts, ', ');
end
