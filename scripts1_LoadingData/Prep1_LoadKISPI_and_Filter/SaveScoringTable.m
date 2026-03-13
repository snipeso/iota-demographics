clear
clc
close all

Parameters = kispiPrepParameters();

MetadataPath = 'D:\Data\KISPISleep\Metadata';
ProcessedInfo = 'D:\Data\KISPISleep\Processed\Specparam';

CSV = readtable(fullfile(MetadataPath, 'Metadata_Children_Sleep.csv'));

for RowIdx = 1:size(CSV, 1)
    Dataset = CSV.Dataset{RowIdx};
    Participant = CSV.Participant{RowIdx};
    Session = replace(CSV.Session{RowIdx}, '_', '');

    if strcmp(Dataset, 'Providence')
        A=1
    end

    File = [Participant, '_', Dataset, '_', Session, '.mat'];

    Path = fullfile(ProcessedInfo, Dataset, File);
    if ~exist(Path, 'file')
        continue
    end

    load(Path, 'Scoring', 'EpochLength')

HypnogramSummary = sprep.scoring.standard_hypnogram_parameters(Scoring, EpochLength);

% create blanks
if ~exist('Metadata', 'var')
    VariableNames = fieldnames(HypnogramSummary);
    Metadata = CSV;

    for VarIdx = 1:numel(VariableNames)
    Metadata.(VariableNames{VarIdx}) = nan(size(CSV, 1), 1);
    end
end

    for VarIdx = 1:numel(VariableNames)
    Metadata.(VariableNames{VarIdx})(RowIdx) = HypnogramSummary.(VariableNames{VarIdx});
    end
end

save(fullfile(MetadataPath, 'SleepScoring.mat'), 'Metadata')

writetable(Metadata, fullfile(MetadataPath, 'SleepScoring.csv'))