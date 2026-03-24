function Result = calculate_icc(DataTable, Formula, FitMethod, Options)
% calculate_icc Minimal wrapper around external ICC.m.
%
% Supported formulas:
%   Outcome ~ 1 + Session + (1|Participant)   -> ICC(A,1)
%   Outcome ~ 1 + (1|Participant)             -> ICC(1,1)
% NOT ACTUALLY USED; gpt nonsense
arguments
    DataTable table
    Formula {mustBeTextScalar}
    FitMethod {mustBeMember(FitMethod, {'REML', 'ML'})} = 'REML' %#ok<INUSA>
    Options.ConfidenceLevel (1,1) double {mustBeGreaterThan(Options.ConfidenceLevel, 0), mustBeLessThan(Options.ConfidenceLevel, 1)} = 0.95
    Options.Display (1,1) logical = true
end

FormulaInfo = i_parseFormula(char(Formula), DataTable);
Alpha = 1 - Options.ConfidenceLevel;
Matrix = i_makeMatrix(DataTable, FormulaInfo);

[ICCValue, LowerCI, UpperCI, FValue, DF1, DF2, PValue] = ICC(Matrix, FormulaInfo.ICCCode, Alpha);
Interpretation = i_interpretICC(ICCValue);
ReportText = i_makeReportText(ICCValue, LowerCI, UpperCI, Options.ConfidenceLevel, Interpretation, FormulaInfo);

Result = struct();
Result.Formula = char(Formula);
Result.FitMethod = FitMethod;
Result.ICC = ICCValue;
Result.ICCLabel = string("ICC(" + FormulaInfo.ICCCode + ")");
Result.ICCModel = FormulaInfo.Model;
Result.ICCType = FormulaInfo.Type;
Result.ICCDefinition = FormulaInfo.Definition;
Result.ConfidenceLevel = Options.ConfidenceLevel;
Result.ConfidenceInterval = [LowerCI UpperCI];
Result.F = FValue;
Result.DF1 = DF1;
Result.DF2 = DF2;
Result.PValue = PValue;
Result.Interpretation = Interpretation;
Result.Matrix = Matrix;
Result.SubjectVariable = char(FormulaInfo.SubjectVariable);
Result.RepeatVariable = char(FormulaInfo.RepeatVariable);
Result.ResponseVariable = char(FormulaInfo.ResponseVariable);
Result.ReportText = ReportText;

if Options.Display
    disp(sprintf('%s = %.3f, %.0f%% CI [%.3f, %.3f] (%s reliability)', ...
        Result.ICCLabel, ICCValue, 100 * Options.ConfidenceLevel, LowerCI, UpperCI, Interpretation))
    disp(ReportText)
end
end

function FormulaInfo = i_parseFormula(Formula, DataTable)
Tokens = regexp(Formula, '^\s*(?<Response>[^\~]+?)\s*\~\s*(?<RHS>.+)\s*$', 'names', 'once');
RandomTokens = regexp(Formula, '\((?<Term>[^|]+)\|(?<Group>[^)]+)\)', 'names');

if isempty(Tokens) || isempty(RandomTokens) || numel(RandomTokens) ~= 1
    error('calculate_icc:UnsupportedFormula', ...
        'Supported formulas are "Outcome ~ 1 + Session + (1|Participant)" and "Outcome ~ 1 + (1|Participant)".')
end

FormulaInfo = struct();
FormulaInfo.ResponseVariable = string(strtrim(Tokens.Response));
FormulaInfo.SubjectVariable = string(strtrim(RandomTokens.Group));
FormulaInfo.RepeatVariable = "";
FormulaInfo.ICCCode = "";
FormulaInfo.Model = "";
FormulaInfo.Type = "single measurement";
FormulaInfo.Definition = "absolute agreement";

RandomTerm = string(strtrim(RandomTokens.Term));
if RandomTerm ~= "1"
    error('calculate_icc:UnsupportedFormula', ...
        'Only random-intercept ICC formulas are supported.')
end

RHSWithoutRandom = regexprep(Tokens.RHS, '\([^)]*\|[^)]*\)', '');
FixedTerms = regexp(char(RHSWithoutRandom), '\+', 'split');
FixedTerms = string(strtrim(FixedTerms));
FixedTerms = FixedTerms(FixedTerms ~= "" & FixedTerms ~= "1");

if isempty(FixedTerms)
    FormulaInfo.ICCCode = "1-1";
    FormulaInfo.Model = "one-way random-effects";
elseif numel(FixedTerms) == 1 && ismember(char(FixedTerms(1)), DataTable.Properties.VariableNames)
    FormulaInfo.RepeatVariable = FixedTerms(1);
    FormulaInfo.ICCCode = "A-1";
    FormulaInfo.Model = "two-way mixed-effects";
else
    error('calculate_icc:UnsupportedFormula', ...
        'Supported formulas are "Outcome ~ 1 + Session + (1|Participant)" and "Outcome ~ 1 + (1|Participant)".')
end
end

function Matrix = i_makeMatrix(DataTable, FormulaInfo)
SubjectVar = char(FormulaInfo.SubjectVariable);
ResponseVar = char(FormulaInfo.ResponseVariable);

if ~ismember(SubjectVar, DataTable.Properties.VariableNames)
    error('calculate_icc:MissingSubjectVariable', 'Missing subject variable "%s".', SubjectVar)
end
if ~ismember(ResponseVar, DataTable.Properties.VariableNames)
    error('calculate_icc:MissingResponseVariable', 'Missing response variable "%s".', ResponseVar)
end

Keep = ~ismissing(DataTable.(SubjectVar)) & ~ismissing(DataTable.(ResponseVar));

if strlength(FormulaInfo.RepeatVariable) == 0
    T = DataTable(Keep, :);
    [Subjects, ~, SubjectIdx] = unique(T.(SubjectVar), 'stable');
    Counts = accumarray(SubjectIdx, 1);
    if any(Counts ~= Counts(1))
        error('calculate_icc:UnbalancedDesign', ...
            'ICC(1,1) wrapper requires the same number of repeated measurements per subject.')
    end

    k = Counts(1);
    Matrix = nan(numel(Subjects), k);
    for SubjectPosition = 1:numel(Subjects)
        Values = T.(ResponseVar)(SubjectIdx == SubjectPosition);
        Matrix(SubjectPosition, :) = reshape(Values, 1, []);
    end
    return
end

RepeatVar = char(FormulaInfo.RepeatVariable);
if ~ismember(RepeatVar, DataTable.Properties.VariableNames)
    error('calculate_icc:MissingRepeatVariable', 'Missing repeat variable "%s".', RepeatVar)
end

Keep = Keep & ~ismissing(DataTable.(RepeatVar));
T = DataTable(Keep, :);

[~, ~, CellIdx] = unique(T(:, {SubjectVar, RepeatVar}), 'rows', 'stable');
CellCounts = accumarray(CellIdx, 1);
if any(CellCounts > 1)
    error('calculate_icc:DuplicateCells', ...
        'Each subject-by-session cell must contain exactly one measurement.')
end

RepeatLevels = unique(T.(RepeatVar), 'stable');
[SubjectValues, ~, SubjectCountIdx] = unique(T.(SubjectVar), 'stable');
SubjectCounts = accumarray(SubjectCountIdx, 1);
CompleteSubjects = SubjectValues(SubjectCounts == numel(RepeatLevels));
T = T(ismember(T.(SubjectVar), CompleteSubjects), :);

if numel(CompleteSubjects) < 2 || numel(RepeatLevels) < 2
    error('calculate_icc:InsufficientData', ...
        'At least two subjects and two repeated measurements are required.')
end

[Subjects, ~, SubjectIdx] = unique(T.(SubjectVar), 'stable');
[Repeats, ~, RepeatIdx] = unique(T.(RepeatVar), 'stable');
Matrix = nan(numel(Subjects), numel(Repeats));

for RowIdx = 1:height(T)
    Matrix(SubjectIdx(RowIdx), RepeatIdx(RowIdx)) = T.(ResponseVar)(RowIdx);
end

if any(isnan(Matrix), 'all')
    error('calculate_icc:UnbalancedDesign', ...
        'The data do not form a complete balanced subject-by-session matrix.')
end
end

function Interpretation = i_interpretICC(ICCValue)
if ICCValue < .50
    Interpretation = 'poor';
elseif ICCValue < .75
    Interpretation = 'moderate';
elseif ICCValue < .90
    Interpretation = 'good';
else
    Interpretation = 'excellent';
end
end

function ReportText = i_makeReportText(ICCValue, LowerCI, UpperCI, ConfidenceLevel, Interpretation, FormulaInfo)
if FormulaInfo.ICCCode == "A-1"
    ReportText = sprintf([ ...
        'ICC(A,1) = %.3f, %.0f%% CI [%.3f, %.3f], indicating %s test-retest reliability. ', ...
        'Reported following Koo and Li as model = %s, type = %s, definition = %s.'], ...
        ICCValue, 100 * ConfidenceLevel, LowerCI, UpperCI, Interpretation, ...
        FormulaInfo.Model, FormulaInfo.Type, FormulaInfo.Definition);
else
    ReportText = sprintf([ ...
        'ICC(1,1) = %.3f, %.0f%% CI [%.3f, %.3f], indicating %s reliability. ', ...
        'Reported following Koo and Li as model = %s, type = %s, definition = %s.'], ...
        ICCValue, 100 * ConfidenceLevel, LowerCI, UpperCI, Interpretation, ...
        FormulaInfo.Model, FormulaInfo.Type, FormulaInfo.Definition);
end
end
