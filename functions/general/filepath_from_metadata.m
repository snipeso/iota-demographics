function [Filepath, Dataset] = filepath_from_metadata(Folder, Metadata, RecordingIdx)

Dataset = Metadata.Dataset{RecordingIdx};
Participant = Metadata.Participant{RecordingIdx};
Session = ['Session', num2str(Metadata.Session(RecordingIdx))];

File = [Participant, '_', Dataset, '_', Session, '.mat'];
Filepath = fullfile(Folder, Dataset, File);
