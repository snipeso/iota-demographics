function [Filepath, Dataset] = filepath_from_metadata(Folder, Metadata, RecordingIdx)

Dataset = Metadata.Dataset{RecordingIdx};

ColNames = Metadata.Properties.VariableNames;

if any(ismember(ColNames, 'ParticipantOriginal'))
    Participant = Metadata.ParticipantOriginal{RecordingIdx};
    Session = ['Session', num2str(Metadata.SessionOriginal(RecordingIdx))];
else
    Participant = Metadata.Participant{RecordingIdx};
    Session = ['Session', num2str(Metadata.Session(RecordingIdx))];
end

File = [Participant, '_', Dataset, '_', Session, '.mat'];
Filepath = fullfile(Folder, Dataset, File);
