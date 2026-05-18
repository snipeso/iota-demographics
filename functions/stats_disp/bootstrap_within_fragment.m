function S = bootstrap_within_fragment(Out)
% Compose a fragment describing the output of bootstrap_within_diff.m:
%   "86% within 2.0 Hz vs 13% chance (95% CI [.10, .17]), p < .001, N = 75"

arguments
    Out struct
end

ObsPctStr    = pct_string(Out.obsProp);
ChancePctStr = pct_string(Out.chanceLevel);
WindowStr    = num2str(Out.minDiff, '%.1f');

S = [ObsPctStr, ' within ', WindowStr, ' Hz vs ', ChancePctStr, ...
    ' chance (95% CI ', ci_string(Out.ci95), '), ', ...
    'p ', p_relation_string(Out.p_ge), ', N = ', n_string(Out.n)];
end
