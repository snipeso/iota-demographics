function Result = fit_twin_ace(MZData, DZData)
% Fit the univariate ACE model used in the Tarokh OpenMx example, together
% with the reduced AE and CE models.

StartParameters = start_parameters(MZData, DZData);
Fits.ACE = fit_model(MZData, DZData, 'ACE', [1 2 3], StartParameters);
Fits.AE = fit_model(MZData, DZData, 'AE', [1 3], ...
    [Fits.ACE.Mean, Fits.ACE.Paths([1 3])]);
Fits.CE = fit_model(MZData, DZData, 'CE', [2 3], ...
    [Fits.ACE.Mean, Fits.ACE.Paths([2 3])]);

ModelNames = {'ACE', 'AE', 'CE'};

AIC = cellfun(@(ModelName) Fits.(ModelName).AIC, ModelNames);
Converged = cellfun(@(ModelName) Fits.(ModelName).Converged, ModelNames);
AIC(~Converged) = Inf;
if all(~isfinite(AIC))
    error('fit_twin_ace:NoModelConverged', 'None of the twin models converged.')
end
[~, BestModelIdx] = min(AIC);
BestModel = ModelNames{BestModelIdx};

Result.Fits = Fits;
Result.BestModel = BestModel;
Result.BestFit = Fits.(BestModel);
Result.N = [nnz(any(isfinite(MZData), 2)), nnz(any(isfinite(DZData), 2))];
Result.NComplete = [nnz(all(isfinite(MZData), 2)), ...
    nnz(all(isfinite(DZData), 2))];
Result.NSingleton = [nnz(xor(isfinite(MZData(:, 1)), isfinite(MZData(:, 2)))), ...
    nnz(xor(isfinite(DZData(:, 1)), isfinite(DZData(:, 2))))];
Result.NObservations = [nnz(isfinite(MZData)), nnz(isfinite(DZData))];
end

function Fit = fit_model(MZData, DZData, ModelName, ActiveComponents, StartParameters)
Options = optimset('Display', 'off', 'MaxIter', 20000, ...
    'MaxFunEvals', 50000, 'TolX', 1e-8, 'TolFun', 1e-8);
[Parameters, NLL, ExitFlag, OptimizerOutput] = fminsearch( ...
    @(Parameters) model_nll(Parameters, MZData, DZData, ActiveComponents), ...
    StartParameters, Options);

Components = zeros(1, 3);
Paths = zeros(1, 3);
Paths(ActiveComponents) = Parameters(2:end);
Components(ActiveComponents) = Paths(ActiveComponents).^2;
Fit.Name = ModelName;
Fit.Mean = Parameters(1);
Fit.Paths = Paths;
Fit.Components = Components;
Fit.Proportions = Components / sum(Components);
Fit.Deviance = 2 * NLL;
Fit.LogLikelihood = -NLL;
Fit.nParameters = numel(Parameters);
Fit.AIC = Fit.Deviance + 2 * Fit.nParameters;
Fit.Converged = ExitFlag > 0;
Fit.ExitFlag = ExitFlag;
Fit.Iterations = OptimizerOutput.iterations;
Fit.FunctionEvaluations = OptimizerOutput.funcCount;
Fit.OptimizerMessage = OptimizerOutput.message;
Fit.TotalVariance = sum(Components);
Fit.ExpectedMZCovariance = Components(1) + Components(2);
Fit.ExpectedDZCovariance = .5*Components(1) + Components(2);
Fit.ImpliedMZCorrelation = Fit.ExpectedMZCovariance / Fit.TotalVariance;
Fit.ImpliedDZCorrelation = Fit.ExpectedDZCovariance / Fit.TotalVariance;
if ~Fit.Converged
    warning('fit_twin_ace:NotConverged', '%s model did not converge.', ModelName)
end
end

function NLL = model_nll(Parameters, MZData, DZData, ActiveComponents)
if any(~isfinite(Parameters))
    NLL = 1e100;
    return
end

Mean = Parameters(1);
Components = zeros(1, 3);
Components(ActiveComponents) = Parameters(2:end).^2;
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

function StartParameters = start_parameters(MZData, DZData)
ObservedValues = [MZData(:); DZData(:)];
ObservedValues = ObservedValues(isfinite(ObservedValues));
StartMean = mean(ObservedValues);
StartVariance = var(ObservedValues);
if ~isfinite(StartVariance) || StartVariance <= 0
    error('fit_twin_ace:NoVariance', 'ACE models require variable observations.')
end

MZComplete = MZData(all(isfinite(MZData), 2), :);
DZComplete = DZData(all(isfinite(DZData), 2), :);
if size(MZComplete, 1) > 1 && size(DZComplete, 1) > 1
    MZCovariance = cov(MZComplete);
    DZCovariance = cov(DZComplete);
    StartComponents = [2*(MZCovariance(1, 2)-DZCovariance(1, 2)), ...
        2*DZCovariance(1, 2)-MZCovariance(1, 2), ...
        MZCovariance(2, 2)-MZCovariance(1, 2)];
else
    StartComponents = nan(1, 3);
end

% These are the Falconer-derived starts used by the OpenMx script. A small
% positive fallback is used only when its square-root start is invalid.
FallbackVariance = StartVariance / 3;
StartComponents(~isfinite(StartComponents) | StartComponents <= 0) = FallbackVariance;
StartParameters = [StartMean, sqrt(StartComponents)];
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
