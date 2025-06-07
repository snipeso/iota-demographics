


Source  = 'E:\Sleep\Preprocessed\Specparam\MAT\EPISL';

Destination = 'D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL';


Files = oscip.list_filenames(Source);


for FileIdx = 1:numel(Files)

    FileParts = split(extractBefore(Files{FileIdx}, '.'), '_');
    Condition = Metadata.Condition(strcmp(Metadata.Participant, FileParts{1}) & ...
        strcmp(replace(Metadata.Session, '_', ''), FileParts{3}));
    if ~strcmp(Condition, 'base')
        continue
    end

    copyfile(fullfile(Source, Files{FileIdx}), Destination)
end