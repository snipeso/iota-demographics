function save_model(Models, Filename, ModelLabels)
% Save a single model or a cell array of models with matching section labels.

if nargin < 3
    ReportText = formattedDisplayText(Models, 'SuppressMarkup', true);
elseif isempty(Models)
    ReportText = "No models were fitted.";
else
    Sections = strings(numel(Models), 1);
    for ModelIdx = 1:numel(Models)
        ModelText = formattedDisplayText(Models{ModelIdx}, 'SuppressMarkup', true);
        Sections(ModelIdx) = "--- " + string(ModelLabels(ModelIdx)) + " ---" + newline + ModelText;
    end
    ReportText = strjoin(Sections, sprintf('\n\n'));
end
writelines(ReportText, Filename, 'Encoding', 'UTF-8');
end
