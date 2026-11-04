Path = 'D:\Data\EPISL\Preprocessed\Specparam\MAT\EPISL\';

Files = deblank(string(ls(Path)));
Files(~contains(Files, '.mat')) = [];

for FileIdx = 1:numel(Files)
    load(fullfile(Path, Files{FileIdx}), 'Scoring', 'Time')
    figure
    plot(Time, Scoring);
    title(Files{FileIdx});
end