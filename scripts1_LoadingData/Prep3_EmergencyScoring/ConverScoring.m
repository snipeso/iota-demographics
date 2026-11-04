
Path = 'I:\Sleep\Preprocessed\Specparam\MAT\ToFix\Score';
fname = 'P123_SleepLearning_Session3_scoringfile.json'; 
fid = fopen(fullfile(Path, fname)); 
raw = fread(fid,inf); 
str = char(raw'); 
fclose(fid); 
scoring_data = jsondecode(str);
Data = scoring_data{1};
Scores = [Data.digit];

Scoring30 = nan(size(Scores));
Scoring30(Scores==1) = 0;
Scoring30(Scores==0) = 1;
Scoring30(Scores<0) = Scores(Scores<0);

OldEpochLength = Data(1).end;
EpochLength = 20;
SampleRate = 125;
nEEGPoints = SampleRate*OldEpochLength*numel(Scoring30);

 Scoring = sprep.utils.resample_array(Scoring30, OldEpochLength, EpochLength, SampleRate, nEEGPoints,'mode');
Time = (1:EpochLength:EpochLength*numel(Scoring))./60/60;
Artefacts = false(128, numel(Scoring));

figure
plot(Time, Scoring);
 Destination = 'I:\Sleep\Preprocessed\Specparam\MAT\SleepLearning';
 Filename = 'P123_SleepLearning_Session3.mat';

 SourceEEG = 'I:\Sleep\Preprocessed\Specparam\MAT\ToFix';
 load(fullfile(SourceEEG, Filename), 'EEG', 'Chanlocs')
 save(fullfile(Destination, Filename), 'Artefacts', 'Time', 'Scoring', 'EEG', 'Chanlocs', '-v7.3')