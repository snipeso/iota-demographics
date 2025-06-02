function thisRecord = nin_night_files(Folder)

content = deblank(string(ls(Folder)));

thisRecord = struct();

thisRecord.file_electrodes_tsv = select_path(Folder, content, 'electrodes');
thisRecord.file_channels_tsv = select_path(Folder, content, 'channels');
thisRecord.file_SCANS = select_path(Folder, content, 'scans');
thisRecord.file_manualmarkers_events_tsv = select_path(Folder, content, 'manualmarkers_events');
thisRecord.file_scsscoringarousals_events_xml = select_path(Folder, content, 'scsscoringarousals_events.xml');
thisRecord.path = string(Folder);
thisRecord.filename = select_path(Folder, content, '.vhdr');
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
