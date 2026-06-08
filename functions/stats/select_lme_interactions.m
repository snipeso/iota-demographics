function Result = select_lme_interactions(Tbl, ResponseVar, FixedMain, CandidateInteractions, RandomEffects)
% Backward selection over a set of candidate interaction terms for a linear
% mixed-effects model. Kept deliberately simple and explicit so every step is
% easy to follow.
%
% Steps
%   1. Fit the FULL model: ResponseVar ~ FixedMain + all CandidateInteractions
%      + RandomEffects. Fitting uses maximum likelihood (ML), because AIC is
%      only comparable across models with different fixed effects when they are
%      fit by ML rather than the fitlme default (REML).
%   2. Try removing each remaining interaction one at a time and refit. If any
%      removal LOWERS the AIC (improves the model), drop the single term whose
%      removal helps the most.
%   3. Repeat step 2 until no further single removal improves the AIC.
%   4. Refit the final, selected model with REML for the reported estimates.
%
% Inputs
%   Tbl                   table of data
%   ResponseVar           response column name, e.g. 'CustomPower_Iota'
%   FixedMain             main-effect terms kept in every model (char), e.g.
%                         'Lab + Age + Bandwidth + CycleIdx + REMDur + PrcntREM'
%   CandidateInteractions cellstr of prunable interactions, e.g.
%                         {'CycleIdx:Bandwidth','REMDur:Bandwidth','PrcntREM:Bandwidth'}
%   RandomEffects         random-effects terms (char), e.g.
%                         '(1|Participant) + (1|Participant:RecordingIndex)'
%
% Output Result struct
%   .Model    final fitted LME (REML)
%   .Formula  final model formula (char)
%   .Kept     interactions retained (cellstr)
%   .Dropped  interactions removed (cellstr)
%   .Log      human-readable description of each selection step (cellstr)

Build = @(Interactions) make_formula(ResponseVar, FixedMain, Interactions, RandomEffects);

% 1) full model, fit with ML so AIC is comparable as fixed effects change
Kept = CandidateInteractions;
Current = fitlme(Tbl, Build(Kept), 'FitMethod', 'ML');
Log = {sprintf('Full model: %s (AIC = %.1f)', Build(Kept), Current.ModelCriterion.AIC)};

% 2-3) drop interactions one at a time, as long as it improves AIC
KeepGoing = true;
while KeepGoing && ~isempty(Kept)
    KeepGoing = false;
    BestAIC = Current.ModelCriterion.AIC;
    BestTerm = '';
    BestModel = Current;
    for TermIdx = 1:numel(Kept)
        Trial = Kept([1:TermIdx-1, TermIdx+1:end]);
        TrialModel = fitlme(Tbl, Build(Trial), 'FitMethod', 'ML');
        if TrialModel.ModelCriterion.AIC < BestAIC - 1e-6
            BestAIC = TrialModel.ModelCriterion.AIC;
            BestTerm = Kept{TermIdx};
            BestModel = TrialModel;
        end
    end
    if ~isempty(BestTerm)
        Log{end+1} = sprintf('Removed %s (AIC improved to %.1f)', BestTerm, BestAIC); %#ok<AGROW>
        Kept(strcmp(Kept, BestTerm)) = [];
        Current = BestModel;
        KeepGoing = true;
    end
end

Dropped = setdiff(CandidateInteractions, Kept, 'stable');
if isempty(Kept)
    Log{end+1} = 'No interaction improved the model: all interactions removed.';
else
    Log{end+1} = ['Retained interaction(s): ', strjoin(Kept, ', ')];
end

% 4) refit the chosen model with REML for the reported estimates
Result.Formula = Build(Kept);
Result.Model   = fitlme(Tbl, Result.Formula);
Result.Kept    = Kept;
Result.Dropped = Dropped;
Result.Log     = Log;
end


function Formula = make_formula(ResponseVar, FixedMain, Interactions, RandomEffects)
% Assemble a Wilkinson formula from its pieces.
Terms = FixedMain;
if ~isempty(Interactions)
    Terms = [Terms, ' + ', strjoin(Interactions, ' + ')];
end
Formula = [ResponseVar, ' ~ ', Terms, ' + ', RandomEffects];
end
