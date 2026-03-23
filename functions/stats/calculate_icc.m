function Result = calculate_icc(DataTable, Formula, FitMethod)
% calculate_icc Fit a linear mixed model and estimate the ICC.
%
% Result = calculate_icc(DataTable, Formula)
% Result = calculate_icc(DataTable, Formula, FitMethod)
%
% ICC is computed as:
%   random-effect variance / (random-effect variance + residual variance)
%
% For models with multiple random-effect terms, the diagonal variance
% components are summed.

arguments
    DataTable table
    Formula {mustBeTextScalar}
    FitMethod {mustBeMember(FitMethod, {'REML', 'ML'})} = 'REML'
end

Model = fitlme(DataTable, char(Formula), 'FitMethod', FitMethod);
[Psi, ResidualVariance] = covarianceParameters(Model);

RandomVariances = nan(numel(Psi), 1);
for GroupIdx = 1:numel(Psi)
    RandomVariances(GroupIdx) = sum(diag(Psi{GroupIdx}));
end

RandomVariance = sum(RandomVariances, 'omitnan');
ICC = RandomVariance / (RandomVariance + ResidualVariance);

if ICC < .50
    Interpretation = 'poor';
elseif ICC < .75
    Interpretation = 'moderate';
elseif ICC < .90
    Interpretation = 'good';
else
    Interpretation = 'excellent';
end

Result = struct();
Result.Model = Model;
Result.Formula = char(Formula);
Result.FitMethod = FitMethod;
Result.ICC = ICC;
Result.RandomVariances = RandomVariances;
Result.RandomVariance = RandomVariance;
Result.ResidualVariance = ResidualVariance;
Result.Interpretation = Interpretation;

disp(['ICC = ', num2str(ICC, '%.3f'), ' (', Interpretation, ' agreement)'])
disp(['random variance = ', num2str(RandomVariance, '%.3f'), ...
    '; residual variance = ', num2str(ResidualVariance, '%.3f')])
