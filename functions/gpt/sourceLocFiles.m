function Files = sourceLocFiles(Folder, Parameters)
% Find only checkpoint files from the current cohort and processing branch.
arguments
    Folder
    Parameters
end

SelectionData = load(fullfile(Parameters.Paths.CleanREM, 'Selection.mat'), 'SelectionID');
SelectionID = SelectionData.SelectionID;
Files = dir(fullfile(Folder, ['*_', Parameters.ProcessingLabel, '.mat']));
KeepFiles = false(size(Files));
for FileIdx = 1:numel(Files)
    Header = load(fullfile(Files(FileIdx).folder, Files(FileIdx).name), 'SelectionID');
    if isfield(Header, 'SelectionID') && isequal(Header.SelectionID, SelectionID)
        KeepFiles(FileIdx) = true;
    else
        warning('Ignoring checkpoint from another or unidentified selection: %s', Files(FileIdx).name)
    end
end
Files = Files(KeepFiles);
end
