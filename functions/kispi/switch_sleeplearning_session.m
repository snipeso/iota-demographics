function CleanSessionLabel = switch_sleeplearning_session(Dataset, UnweildySessionLabel)

if strcmp(Dataset, 'SleepLearning')
    switch UnweildySessionLabel
        case 'Session_1_1'
            CleanSessionLabel = 'Session_1';
        case 'Session_1_2'
            CleanSessionLabel = 'Session_2';
        case 'Session_2'
            CleanSessionLabel = 'Session_3';
        case 'Session_3'
            CleanSessionLabel = 'Session_4';
        otherwise
            error('something is wrong with the sessions')
    end
else
    CleanSessionLabel = UnweildySessionLabel;
end