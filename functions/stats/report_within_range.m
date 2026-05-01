
function report_within_range(Vec1, Vec2, Variable, RangeHz, Label)

Valid = ~isnan(Vec1) & ~isnan(Vec2);

Vec1 = Vec1(Valid);
Vec2 = Vec2(Valid);

Match = abs(Vec2 - Vec1) <= RangeHz;
ObsProp = mean(Match);
Out = bootstrap_within_diff(Vec1, Vec2, RangeHz);

pStr = ['=', num2str(Out.p_ge, '%.3f')];
if Out.p_ge < 0.001
    pStr = '<.001';
end

disp([Label, ' ', Variable, ' within ', num2str(RangeHz), ' Hz: ', ...
    num2str(round(100*ObsProp, 1)), '% (', num2str(sum(Match)), '/', num2str(nnz(Valid)), ' valid pairs); ', ...
    'chance=', num2str(round(100*Out.chanceLevel, 1)), '% (p', pStr, ')'])
end
