function S = ttest_fragment(t, p, d, df)
% Compose a t-test fragment: "t(df) = 22.22, p = .032, d = .18, N = 312".
% Pass df as a scalar; if you'd rather report N, pass it via df with the
% name auto-inferred? No — keep it simple: this prints "df = X". For N,
% concatenate manually.

arguments
    t (1,1) double
    p (1,1) double
    d (1,1) double = NaN
    df = []
end

Parts = {['t = ', t_string(t)], ['p ', p_relation_string(p)]};
if isfinite(d)
    Parts{end+1} = ['d = ', d_string(d)];
end
if ~isempty(df) && isfinite(df)
    Parts{end+1} = ['df = ', n_string(df)];
end
S = strjoin(Parts, ', ');
end
