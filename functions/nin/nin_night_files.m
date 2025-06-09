function thisRecord = nin_night_files(Folder, Tag)
arguments
    Folder
    Tag = '';
end

content = deblank(string(ls(Folder)));

if ~isempty(Tag)
    content_specific = content(contains(content, Tag)); % folder can have multiple runs, but the same channel files
else
    content_specific = content;
end

thisRecord = struct();

thisRecord.file_electrodes_tsv = select_path(Folder, content, 'electrodes');
thisRecord.file_channels_tsv = select_path(Folder, content, 'channels');
thisRecord.file_SCANS = select_path(Folder, content, 'scans');
thisRecord.file_manualmarkers_events_tsv = select_path(Folder, content_specific, 'manualmarkers_events');
thisRecord.file_scsscoringarousals_events_xml = select_path(Folder, content_specific, 'scsscoringarousals_events.xml');
thisRecord.path = string(Folder);
thisRecord.filename = select_path(Folder, content_specific, '.vhdr');
thisRecord.filename = extractAfter(thisRecord.filename, thisRecord.path);

end



function Path = select_path(Folder, content, filetype)

% get file
File = content(contains(content, filetype));

% check if there's only 1    
if numel(File)<1
    warning(['missing ', filetype])
    Path = '';
    return
else
   File = File(1);
end

% make path
Path = fullfile(Folder, File);

end
