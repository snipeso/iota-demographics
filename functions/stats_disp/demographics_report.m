function Paragraphs = demographics_report(Models)
% Build the manuscript paragraphs describing the demographic effects on the
% iota peak measures, one paragraph per factor:
%   1) age      -- both datasets (Zurich/KISPI sentence, then Amsterdam/NIN)
%   2) sex      -- both datasets (Zurich/KISPI sentence, then Amsterdam/NIN)
%   3) ADHD     -- Zurich only
%   4) insomnia -- Amsterdam only
% Within each factor x dataset, the SIGNIFICANT measures are listed first (with
% their stats), then the non-significant ones, always in the order: prevalence,
% frequency, amplitude, bandwidth. The wording adapts to which measures come
% out significant, so the paragraphs regenerate verbatim when the numbers
% change. Edit the display names / contrast labels below to retune the prose.
%
% Input: Models, a struct with fields KISPI and NIN, each itself a struct whose
% fields (any of Prevalence/Frequency/Amplitude/Bandwidth) are fitted models
% (LinearMixedModel / GeneralizedLinearMixedModel, or any object exposing a
% .Coefficients table with Name/Estimate/tStat/pValue/DF columns).

Measures  = {'Prevalence', 'Frequency', 'Amplitude', 'Bandwidth'};
LongName  = {'the prevalence of iota', 'iota peak frequency', ...
             'iota peak amplitude', 'iota peak bandwidth'};
ShortName = {'prevalence', 'frequency', 'amplitude', 'bandwidth'};

Zurich    = 'the Zurich children''s dataset';
Amsterdam = 'the Amsterdam adult dataset';

% 1) age: continuous, present in both datasets -> two sentences in one
% paragraph. No contrast label (continuous predictor).
Age = struct('Coef', 'Age', 'Factor', 'age', ...
    'Contrast', '', 'MentionDataset', true);
Paragraphs{1} = [ ...
    factor_sentence(Models.KISPI, Age, Zurich,    Measures, LongName, ShortName), ' ', ...
    factor_sentence(Models.NIN,   Age, Amsterdam, Measures, LongName, ShortName)];

% 2) sex: present in both datasets -> two sentences in one paragraph
Sex = struct('Coef', 'Sex_m', 'Factor', 'sex', ...
    'Contrast', 'female as reference', 'MentionDataset', true);
Paragraphs{2} = [ ...
    factor_sentence(Models.KISPI, Sex, Zurich,    Measures, LongName, ShortName), ' ', ...
    factor_sentence(Models.NIN,   Sex, Amsterdam, Measures, LongName, ShortName)];

% 3) ADHD: Zurich only
ADHD = struct('Coef', 'Group_ADHD', 'Factor', 'ADHD', ...
    'Contrast', 'controls vs ADHD', 'MentionDataset', false);
Paragraphs{3} = factor_sentence(Models.KISPI, ADHD, Zurich, Measures, LongName, ShortName);

% 4) insomnia: Amsterdam only
Insomnia = struct('Coef', 'Group_insomnia', 'Factor', 'insomnia', ...
    'Contrast', 'controls vs insomnia', 'MentionDataset', false);
Paragraphs{4} = factor_sentence(Models.NIN, Insomnia, Amsterdam, Measures, LongName, ShortName);
end


function S = factor_sentence(DatasetModels, Cfg, DatasetName, Measures, LongName, ShortName)
% One sentence describing the effect of Cfg.Factor across the (ordered)
% Measures in one dataset: significant measures first, then the rest. Each
% measure's stats string is taken from lme_term_fragment (beta, t, p, df).

nM = numel(Measures);
Found = false(1, nM);
Sig   = false(1, nM);
Str   = cell(1, nM);
for k = 1:nM
    if ~isfield(DatasetModels, Measures{k}); continue; end
    Model  = DatasetModels.(Measures{k});
    RowIdx = strcmp(Model.Coefficients.Name, Cfg.Coef);
    if ~any(RowIdx); continue; end
    Found(k) = true;
    Sig(k)   = Model.Coefficients.pValue(RowIdx) < 0.05;
    Str{k}   = lme_term_fragment(Model, Cfg.Coef);
end

if ~any(Found)
    S = sprintf('No %s model could be fit in %s.', Cfg.Factor, DatasetName);
    return
end

SigIdx = find(Found & Sig);
NonIdx = find(Found & ~Sig);

if ~isempty(SigIdx)
    % significant measures: long names, contrast label on the first one only
    Parts = cell(1, numel(SigIdx));
    for j = 1:numel(SigIdx)
        k = SigIdx(j);
        StatStr = Str{k};
        if j == 1 && ~isempty(Cfg.Contrast)
            StatStr = [Cfg.Contrast, ': ', StatStr];
        end
        Parts{j} = [LongName{k}, ' (', StatStr, ')'];
    end
    SigClause = strjoin(Parts, ', ');

    if Cfg.MentionDataset
        S = ['In ', DatasetName, ', there was a significant effect of ', ...
            Cfg.Factor, ' on ', SigClause];
    else
        S = ['There was a significant effect of ', Cfg.Factor, ' on ', SigClause];
    end

    if ~isempty(NonIdx)
        NonParts = cell(1, numel(NonIdx));
        for j = 1:numel(NonIdx)
            k = NonIdx(j);
            NonParts{j} = [ShortName{k}, ' (', Str{k}, ')'];
        end
        S = [S, ', but not ', join_or(NonParts)];
    end
    S = [S, '.'];
else
    % nothing significant: list every available measure in one parenthesis
    FoundIdx = find(Found);
    Parts = cell(1, numel(FoundIdx));
    for j = 1:numel(FoundIdx)
        k = FoundIdx(j);
        Parts{j} = [ShortName{k}, ': ', Str{k}];
    end
    AllClause = strjoin(Parts, '; ');
    if Cfg.MentionDataset
        S = ['The effect of ', Cfg.Factor, ' was never significant in ', ...
            DatasetName, ' (', AllClause, ').'];
    else
        S = ['The effect of ', Cfg.Factor, ' was never significant (', AllClause, ').'];
    end
end
end


function S = join_or(Parts)
% Join strings as "a, b, or c" ("a, or b" for two; "a" for one).
if numel(Parts) == 1
    S = Parts{1};
elseif numel(Parts) == 2
    S = [Parts{1}, ', or ', Parts{2}];
else
    S = [strjoin(Parts(1:end-1), ', '), ', or ', Parts{end}];
end
end
