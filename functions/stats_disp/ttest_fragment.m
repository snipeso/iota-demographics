function S = ttest_fragment(t, p, d, N, df)
% Compose a t-test fragment: "t = 22.22, p = .032, d = .18, N = 312".
% Reports the sample size N by default. The degrees of freedom (df) are only
% reported when explicitly passed via the 5th argument, since df is only
% informative when it differs substantially from the sample size (e.g.
% Welch-corrected unpaired tests). Pass [] / NaN to omit either.

arguments
    t (1,1) double
    p (1,1) double
    d (1,1) double = NaN
    N = []
    df = []
end

Parts = {['t = ', t_string(t)], ['p ', p_relation_string(p)]};
if isfinite(d)
    Parts{end+1} = ['d = ', d_string(d)];
end
if ~isempty(N) && isfinite(N)
    Parts{end+1} = ['N = ', n_string(N)];
end
if ~isempty(df) && isfinite(df)
    Parts{end+1} = ['df = ', n_string(df)];
end
S = strjoin(Parts, ', ');
end
