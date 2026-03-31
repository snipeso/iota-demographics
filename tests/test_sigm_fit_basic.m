function test_sigm_fit_basic()
% Basic direct tests for oscip.external.sigm_fit with arrays that should
% fit a stable increasing sigmoid.

commonParameters();

Sigmoid = @(Param, X) Param(1) + (Param(2) - Param(1)) ./ ...
    (1 + 10.^((Param(3) - X) * Param(4)));

XClean = (0:0.5:10)';
TrueParam = [0.8 2.4 5.0 0.9];
YClean = Sigmoid(TrueParam, XClean);

[ParamClean, StatClean] = oscip.external.sigm_fit(XClean, YClean, [], [], 0);

assert(numel(ParamClean) == 4)
assert(all(isfinite(ParamClean)))
assert(all(abs(ParamClean - TrueParam) < [0.05 0.05 0.2 0.1]))
assert(isfield(StatClean, 'ypred'))
assert(numel(StatClean.ypred) == numel(XClean))

XBasic = (0:10)';
YBasic = [0.82; 0.83; 0.84; 0.90; 1.05; 1.55; 2.05; 2.25; 2.33; 2.37; 2.39];
[ParamBasic, StatBasic] = oscip.external.sigm_fit(XBasic, YBasic, [], [], 0);

assert(all(isfinite(ParamBasic)))
assert(ParamBasic(1) < ParamBasic(2))
assert(ParamBasic(3) > min(XBasic) && ParamBasic(3) < max(XBasic))
assert(ParamBasic(4) > 0)

ResidualsBasic = YBasic - StatBasic.ypred(:);
assert(sqrt(mean(ResidualsBasic.^2)) < 0.1)
end
