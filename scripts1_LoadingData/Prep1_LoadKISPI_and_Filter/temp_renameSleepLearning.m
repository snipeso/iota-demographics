

OldLocation = 'E:\Sleep\Preprocessed\Specparam\MAT\SleepLearning_Old';
Destination = 'E:\Sleep\Preprocessed\Specparam\MAT\SleepLearning';
Files =  list_filenames(OldLocation);

for FileIdx = 1:numel(Files)
    File = Files{FileIdx};
        if contains(File, 'Session3')
            NewSession = 'Session4';
            Session = 'Session3';
        elseif contains(File, 'Session2')
            NewSession = 'Session3';
            Session =  'Session2';
        elseif  contains(File, 'Session11')
            NewSession = 'Session1';
            Session = 'Session11';
        elseif contains(File, 'Session12')
            NewSession = 'Session2';
            Session = 'Session12';
        else
            warning(['didnt work for ', File])
            continue
        end
        NewFile = replace(File, Session, NewSession);
copyfile(fullfile(OldLocation, File), fullfile(Destination, NewFile))
end