% UNUSED: incomplete metadata/session-label scratch script; not part of the V2.2 pipeline.
clear
clc
close all


OriginalSessionLabels = struct();

OriginalSessionLabels.ADHD.Session_1 = ''; % since there was only one session, nothing was written in the original filename
OriginalSessionLabels.Providence = OriginalSessionLabels.ADHD;

OriginalSessionLabels.BMS.Session_1 = 'session1';
OriginalSessionLabels.BMS.Session_2 = 'session2';
OriginalSessionLabels.BMS.Session_3 = 'session3';
OriginalSessionLabels.BMS.Session_4 = 'session4';
OriginalSessionLabels.BMSAdults = OriginalSessionLabels.BMS;
OriginalSessionLabels.BMSSL = OriginalSessionLabels.BMS;
OriginalSessionLabels.BMSSLmemo = OriginalSessionLabels.BMS;
OriginalSessionLabels.Rebound = OriginalSessionLabels.BMS;
OriginalSessionLabels.Synhom = OriginalSessionLabels.BMS;

% OriginalSessionLabels.SleepLearning.Session_1_1 = 'Session1'; % I messed up coding the new sessions this way; Prep3 will fix it
% OriginalSessionLabels.SleepLearning.Session_1_2 = 'Session2';
OriginalSessionLabels.SleepLearning.Session_1 = 'Session1'; % I messed up coding the new sessions this way; Prep3 will fix it
OriginalSessionLabels.SleepLearning.Session_2 = 'Session2';
OriginalSessionLabels.SleepLearning.Session_3 = 'FU_'; % underscore is so that "contains" doesn't group all FU2s as well; Session2 will become session 3, etc
OriginalSessionLabels.SleepLearning.Session_4 = 'FU2_';

OriginalSessionLabels.EPISL.Session_1 = 'W1';
OriginalSessionLabels.EPISL.Session_2 = 'W2';

OriginalSessionLabels.EmoReact.Session_1 = 'adapt';
OriginalSessionLabels.EmoReact.Session_2 = 'exp';


ProcessedInfo = 'D:\Data\KISPISleep\Processed\Specparam';

CSV = readtable(fullfile('D:\Data\KISPISleep\Metadata', 'Metadata_Children_Sleep.csv'));

for RowIdx = 1:size(CSV, 1)
    Dataset = CSV.Dataset{RowIdx};
    Participant = CSV.Participant{RowIdx};
    Session = 
end
