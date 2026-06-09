function S = cycle_power_report(Model)
% Build the manuscript paragraph for the combined linear mixed-effects model of
% cycle power (e.g. CustomPower_Iota ~ Lab + Age + Bandwidth + CycleIdx +
% REMDur, with backward-selected Bandwidth interactions; see
% select_lme_interactions). Companion to demographics_report.m.
%
% The paragraph describes the three substantive predictors -- bandwidth
% (broad vs narrow), sleep cycle (CycleIdx) and REM duration (REMDur) -- as
% main effects, then their interactions with bandwidth, signing each
% significant interaction (negative/positive). The wording adapts to which
% effects are significant, and an interaction that was pruned during selection
% (absent from Model) is reported as not retained, so the paragraph
% regenerates verbatim when the numbers (or the selected model) change.
%
% Coefficient names follow the formula term order and the categorical
% Bandwidth reference level (narrow), giving Bandwidth_broad, CycleIdx,
% REMDur, CycleIdx:Bandwidth_broad and REMDur:Bandwidth_broad.
%
% Input:  Model, the fitted LinearMixedModel (Selected.Model from
%         select_lme_interactions for the band of interest).
% Output: S, one paragraph (char) ready to paste into the article.

% main effects: {coefficient name, display name, contrast label}
Main = { ...
    'Bandwidth_broad', 'bandwidth',    'broad vs narrow'; ...
    'CycleIdx',        'sleep cycle',  ''; ...
    'REMDur',          'REM duration', ''};

% interactions with bandwidth: {coefficient name, display name}
Inter = { ...
    'CycleIdx:Bandwidth_broad', 'sleep cycle'; ...
    'REMDur:Bandwidth_broad',   'REM duration'};

S = [main_clause(Model, Main), interaction_clause(Model, Inter)];
end


function S = main_clause(Model, Main)
% "We found significant main effects of A (...), B (...) and C (...)[, but no
% significant effect of D (...)]" -- no trailing period, so the interaction
% clause can continue or close the sentence.
nM   = size(Main, 1);
Sig  = false(1, nM);
Disp = cell(1, nM);
for k = 1:nM
    [Found, P] = coef_lookup(Model, Main{k, 1});
    Stat = lme_term_fragment(Model, Main{k, 1});
    if ~isempty(Main{k, 3})
        Stat = [Main{k, 3}, ': ', Stat];
    end
    Disp{k} = [Main{k, 2}, ' (', Stat, ')'];
    Sig(k)  = Found && P < 0.05;
end

SigIdx = find(Sig);
NonIdx = find(~Sig);
if ~isempty(SigIdx)
    S = ['We found significant main effects of ', join_and(Disp(SigIdx))];
    if ~isempty(NonIdx)
        S = [S, ', but no significant effect of ', join_and(Disp(NonIdx))];
    end
else
    S = ['We found no significant main effects of ', join_and(Disp(NonIdx))];
end
end


function S = interaction_clause(Model, Inter)
% Describe the bandwidth interactions, signing each significant one. Returns a
% string that completes the sentence opened by main_clause (it carries the
% closing period).
nI      = size(Inter, 1);
Sig     = false(1, nI);
Sign    = cell(1, nI);
Disp    = cell(1, nI);
for k = 1:nI
    [Found, P, Est] = coef_lookup(Model, Inter{k, 1});
    if Found
        Sig(k)  = P < 0.05;
        Sign{k} = sign_word(Est);
        Disp{k} = [Inter{k, 2}, ' (', lme_term_fragment(Model, Inter{k, 1}), ')'];
    else
        % pruned during backward selection
        Disp{k} = [Inter{k, 2}, ' (not retained)'];
    end
end

SigIdx  = find(Sig);
RestIdx = find(~Sig);

if isempty(SigIdx)
    % no significant interaction: close the main sentence, add a second one
    S = ['. There was no significant interaction with bandwidth for ', ...
        join_and(Disp(RestIdx)), '.'];
    return
end

Signs = Sign(SigIdx);
if all(strcmp(Signs, Signs{1}))
    % shared sign -> "a significant <sign> interaction with bandwidth for
    % [both] X and Y"
    SigPhrase = ['a significant ', Signs{1}, ...
        ' interaction with bandwidth for ', join_both(Disp(SigIdx))];
else
    % mixed signs -> spell each out
    Each = cell(1, numel(SigIdx));
    for j = 1:numel(SigIdx)
        k = SigIdx(j);
        if j == 1
            Each{j} = ['a significant ', Sign{k}, ...
                ' interaction with bandwidth for ', Disp{k}];
        else
            Each{j} = ['a significant ', Sign{k}, ' interaction for ', Disp{k}];
        end
    end
    SigPhrase = join_and(Each);
end

S = [', as well as ', SigPhrase];
if ~isempty(RestIdx)
    S = [S, '; no significant interaction with bandwidth emerged for ', ...
        join_and(Disp(RestIdx))];
end
S = [S, '.'];
end


function [Found, P, Est] = coef_lookup(Model, Name)
% Look up one coefficient by name; returns Found=false (P, Est = NaN) when the
% term is absent (e.g. an interaction removed during selection).
RowIdx = strcmp(Model.Coefficients.Name, Name);
Found  = any(RowIdx);
if Found
    P   = Model.Coefficients.pValue(RowIdx);
    Est = Model.Coefficients.Estimate(RowIdx);
else
    P   = NaN;
    Est = NaN;
end
end


function W = sign_word(Est)
if Est < 0
    W = 'negative';
else
    W = 'positive';
end
end


function S = join_and(Parts)
% "a, b and c" ("a and b" for two; "a" for one).
if numel(Parts) == 1
    S = Parts{1};
elseif numel(Parts) == 2
    S = [Parts{1}, ' and ', Parts{2}];
else
    S = [strjoin(Parts(1:end-1), ', '), ' and ', Parts{end}];
end
end


function S = join_both(Parts)
% Like join_and but prefixes "both " in the two-item case, matching the
% template prose ("for both sleep cycle and REM duration").
if numel(Parts) == 2
    S = ['both ', Parts{1}, ' and ', Parts{2}];
else
    S = join_and(Parts);
end
end
