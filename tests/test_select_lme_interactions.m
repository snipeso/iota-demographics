function test_select_lme_interactions()
% Backward selection should keep an interaction that carries real signal and
% drop one that is pure noise. Data are built with a strong x:g interaction
% and a useless z:g interaction.
rng(7);
nPart = 40; nObs = 6; N = nPart * nObs;
PartId = repelem((1:nPart)', nObs);
Participant = categorical(PartId);
gPart = repmat({'A'; 'B'}, nPart/2, 1);            % between-participant 2-level factor
g = categorical(gPart(PartId));
x = repmat(linspace(-1, 1, nObs)', nPart, 1);
z = randn(N, 1);                                   % unrelated predictor (independent of x)
partIntercept = randn(nPart, 1);
y = 0.2*x + 2.0*x.*double(g == 'B') + partIntercept(PartId) + 0.1*randn(N, 1);
Tbl = table(y, x, z, g, Participant);

Result = select_lme_interactions(Tbl, 'y', 'g + x + z', ...
    {'x:g', 'z:g'}, '(1|Participant)');

% the real interaction is kept, the noise one is dropped
assert(ismember('x:g', Result.Kept))
assert(ismember('z:g', Result.Dropped))

% structural guarantees
assert(ischar(Result.Formula))
assert(contains(Result.Formula, 'x:g'))
assert(~contains(Result.Formula, 'z:g'))
assert(isa(Result.Model, 'LinearMixedModel'))
assert(iscell(Result.Log) && ~isempty(Result.Log))
% every candidate is either kept or dropped, exactly once
assert(isequal(sort([Result.Kept, Result.Dropped]), {'x:g', 'z:g'}))
end
