function S = bootstrap_within_fragment(Out, NLabel, Units)
% Compose a fragment describing the output of bootstrap_within_diff.m:
%   "86% within 2.0 vs 13% chance (95% CI [.10, .17]), p < .001, Np = 75"
% Units is optional; pass a measurement unit such as 'Hz' or 's' when needed.

arguments
    Out struct
    NLabel (1,:) char = 'Np'
    Units (1,:) char = ''
end

ObsPctStr    = pct_string(Out.obsProp);
ChancePctStr = pct_string(Out.chanceLevel);
WindowStr    = num2str(Out.minDiff, '%.1f');
if ~isempty(Units); WindowStr = [WindowStr, ' ', Units]; end

S = [ObsPctStr, ' within ', WindowStr, ' vs ', ChancePctStr, ...
    ' chance (95% CI ', ci_string(Out.ci95), '), ', ...
    'p ', p_relation_string(Out.p_ge), ', ', NLabel, ' = ', n_string(Out.n)];
end
