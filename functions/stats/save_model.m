function save_model(Model, Filename)
% Save the full MATLAB model display as a plain-text supplementary file.

ModelText = formattedDisplayText(Model, 'SuppressMarkup', true);
writelines(ModelText, Filename, 'Encoding', 'UTF-8');
end
