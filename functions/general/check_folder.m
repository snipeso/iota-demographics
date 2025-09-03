function Folder = check_folder(Folder)
% creates a folder if it doesn't exist

if ~exist(Folder, 'dir')
    mkdir(Folder)
end