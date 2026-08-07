function Result = fit_twin_ace(MZData, DZData)
% Fit the univariate ACE model used in the Tarokh OpenMx example, together
% with the reduced AE, CE, and E models.

ModelNames = {'ACE', 'AE', 'CE', 'E'};
ActiveComponents = {[1 2 3], [1 3], [2 3], 3};

for ModelIdx = 1:numel(ModelNames)
    ModelName = ModelNames{ModelIdx};
    Fits.(ModelName) = fit_model(MZData, DZData, ModelName, ...
        ActiveComponents{ModelIdx}); %#ok<AGROW>
end

Tests.ACE_AE = compare_models(Fits.ACE, Fits.AE);
Tests.ACE_CE = compare_models(Fits.ACE, Fits.CE);
Tests.ACE_E = compare_models(Fits.ACE, Fits.E);
Tests.AE_E = compare_models(Fits.AE, Fits.E);
Tests.CE_E = compare_models(Fits.CE, Fits.E);

AIC = cellfun(@(ModelName) Fits.(ModelName).AIC, ModelNames);
Converged = cellfun(@(ModelName) Fits.(ModelName).Converged, ModelNames);
AIC(~Converged) = Inf;
if all(~isfinite(AIC))
    error('fit_twin_ace:NoModelConverged', 'None of the twin models converged.')
end
[~, BestModelIdx] = min(AIC);
BestModel = ModelNames{BestModelIdx};

if strcmp(BestModel, 'AE')
    GeneticTest = Tests.AE_E;
else
    GeneticTest = Tests.ACE_CE;
end

Result.Fits = Fits;
Result.Tests = Tests;
Result.BestModel = BestModel;
Result.BestFit = Fits.(BestModel);
Result.GeneticTest = GeneticTest;
Result.N = [nnz(any(isfinite(MZData), 2)), nnz(any(isfinite(DZData), 2))];
end

function Fit = fit_model(MZData, DZData, ModelName, ActiveComponents)
ObservedValues = [MZData(:); DZData(:)];
ObservedValues = ObservedValues(isfinite(ObservedValues));
StartMean = mean(ObservedValues);
StartVariance = var(ObservedValues);
if ~isfinite(StartVariance) || StartVariance <= 0
    error('fit_twin_ace:NoVariance', 'ACE models require variable observations.')
end
StartParameters = [StartMean, ...
    repmat(log(StartVariance / numel(ActiveComponents)), 1, numel(ActiveComponents))];

Options = optimset('Display', 'off', 'MaxIter', 20000, ...
    'MaxFunEvals', 50000, 'TolX', 1e-8, 'TolFun', 1e-8);
[Parameters, NLL, ExitFlag] = fminsearch( ...
    @(Parameters) model_nll(Parameters, MZData, DZData, ActiveComponents), ...
    StartParameters, Options);

Components = zeros(1, 3);
Components(ActiveComponents) = exp(Parameters(2:end));
Fit.Name = ModelName;
Fit.Mean = Parameters(1);
Fit.Components = Components;
Fit.Proportions = Components / sum(Components);
Fit.Deviance = 2 * NLL;
Fit.nParameters = numel(Parameters);
Fit.AIC = Fit.Deviance + 2 * Fit.nParameters;
Fit.Converged = ExitFlag > 0;
if ~Fit.Converged
    warning('fit_twin_ace:NotConverged', '%s model did not converge.', ModelName)
end
end

function NLL = model_nll(Parameters, MZData, DZData, ActiveComponents)
if any(~isfinite(Parameters)) || any(abs(Parameters(2:end)) > 30)
    NLL = 1e100;
    return
end

Mean = Parameters(1);
Components = zeros(1, 3);
Components(ActiveComponents) = exp(Parameters(2:end));
A = Components(1);
C = Components(2);
E = Components(3);
Variance = A + C + E;

MZCovariance = [Variance, A+C; A+C, Variance];
DZCovariance = [Variance, .5*A+C; .5*A+C, Variance];
NLL = group_nll(MZData, Mean, MZCovariance) + ...
    group_nll(DZData, Mean, DZCovariance);
if ~isfinite(NLL); NLL = 1e100; end
end

function NLL = group_nll(Data, Mean, Covariance)
NLL = 0;
CompletePairRows = all(isfinite(Data), 2);
if any(CompletePairRows)
    [CholeskyFactor, CholeskyFailed] = chol(Covariance);
    if CholeskyFailed
        NLL = Inf;
        return
    end
    Residuals = Data(CompletePairRows, :) - Mean;
    LogDeterminant = 2 * sum(log(diag(CholeskyFactor)));
    SquaredDistance = sum((Residuals / CholeskyFactor).^2, 2);
    NLL = NLL + .5 * sum(2*log(2*pi) + LogDeterminant + SquaredDistance);
end

SingleTwinRows = xor(isfinite(Data(:, 1)), isfinite(Data(:, 2)));
if any(SingleTwinRows)
    SingleValues = Data(SingleTwinRows, :);
    SingleValues = SingleValues(isfinite(SingleValues));
    Variance = Covariance(1, 1);
    NLL = NLL + .5 * sum(log(2*pi*Variance) + (SingleValues-Mean).^2/Variance);
end
end

function Test = compare_models(FullModel, ReducedModel)
Test.LR = max(0, ReducedModel.Deviance - FullModel.Deviance);
Test.df = FullModel.nParameters - ReducedModel.nParameters;
Test.p = chi2cdf(Test.LR, Test.df, 'upper');
end
