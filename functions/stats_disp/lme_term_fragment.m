function S = lme_term_fragment(Model, Coefficient)
% Compose a fragment for one fixed-effects term of a fitted LME/GLME:
%   "beta = X.XXX, t = X.XX, p = .XXX, df = X"
% Returns 'term not in model' if the coefficient name is not found.
%
% Companion to functions/stats/disp_mixed_stat.m (which prints; this
% returns a string for composition into a results sentence).

arguments
    Model
    Coefficient (1,:) char
end

RowIdx = strcmp(Model.Coefficients.Name, Coefficient);
if ~any(RowIdx)
    S = ['(', Coefficient, ' not in model)'];
    return
end

Estimate = Model.Coefficients.Estimate(RowIdx);
tStat    = Model.Coefficients.tStat(RowIdx);
PValue   = Model.Coefficients.pValue(RowIdx);
DF       = Model.Coefficients.DF(RowIdx);

S = strjoin({ ...
    ['beta = ', num2str(Estimate, '%.3f')], ...
    ['t = ', num_string(tStat)], ...
    ['p ', p_relation_string(PValue)], ...
    ['df = ', n_string(DF)]}, ...
    ', ');
end
