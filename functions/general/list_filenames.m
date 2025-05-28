function Folder = list_filenames(Folder, Extention)
% little function for getting whatever is inside a folder, ignoring the
% stupid dots and turning everything into a string
arguments
    Folder
    Extention = ''
end

Folder = deblank(string(ls(Folder)));

Folder(strcmp(Folder, ".")) = [];
Folder(strcmp(Folder, "..")) = [];

if ~isempty(Extention)
    Folder(~contains(Folder, Extention), :) = [];
end