function S = icc_fragment(ICCValue, CI, PValue)
% Compose an ICC fragment: "ICC = .93 [.90, .95], p < .001". CI and p
% are optional.

arguments
    ICCValue (1,1) double
    CI = []
    PValue = []
end

Parts = {['ICC = ', r_string(ICCValue)]};
if ~isempty(CI) && all(isfinite(CI))
    Parts{end} = [Parts{end}, ' ', ci_string(CI(:)')];
end
if ~isempty(PValue) && isfinite(PValue)
    Parts{end+1} = ['p ', p_relation_string(PValue)];
end
S = strjoin(Parts, ', ');
end
