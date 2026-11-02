function [Filepath, SessionTitle] = extract_filepath(Filename, Paths)

FileParts = strsplit(Filename, '_');
Folder = FileParts{2};
Filepath = fullfile(Paths.Processed, "Specparam", Folder, Filename);

Session = extractBefore(FileParts{3}, '.mat');

if strcmp(Session, 'Session1')
    SessionTitle = 'Night 1';
else
    SessionTitle = 'Night 2';
end

end
