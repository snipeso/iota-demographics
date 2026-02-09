clear
clc
close all



% Step1: move problematic file to the folder here:
Path = 'I:\Sleep\Preprocessed\Specparam\MAT\ToFix';
Destination = fullfile(Path, 'Score');

if ~exist(Destination, 'dir')
    mkdir(Destination)
end

% STEP2: change the filename in this script:
Filename = 'P123_SleepLearning_Session3.mat';
% Step3: run this script
% Step4: open up ScoringHero, score the data.
% Step5: Run ConverScoring.m



linenoise = 50;

% Channels used for sleep scoring
channelscoring = [24 124 36 104 70 83 57 100 128 1 125 32 107 113];
%%%%              1   2   3   4  5  6  7  8   9  10 11 12 13  14



load(fullfile(Path, Filename), 'EEG')


EEGStruct = EEG;
EEG = EEG.data(channelscoring, :);


srateOrig = EEGStruct.srate;
srateOrigFilt = srateOrig;
srateDwn    = 125;

% Remove DC shift
% *********************************************************************

RC              = 1.0/(0.1*2*pi);
dt              = 1.0/srateOrigFilt;
alpha           = RC/(RC + dt);
DC_filter_num   = [alpha -alpha];
DC_filter_den   = [1 -alpha];

% EEG
% *********************************************************************        



 EEG=double(EEG);
    EEG = [ ...
        EEG(1,:) - EEG(8, :); ...
        EEG(2,:) - EEG(7, :); ...
        EEG(3,:) - EEG(8, :); ...
        EEG(4,:) - EEG(7, :); ...
        EEG(5,:) - EEG(8, :); ...
        EEG(6,:) - EEG(7, :); ...
        EEG(9,:) - EEG(10, :); ...
        EEG(11,:) - EEG(12, :); ...
        EEG(13,:) - EEG(14, :) ...
        ];    
    ndxEEG  = 1:6;
    ndxEOG  = 7:8;
    ndxEMG  = 9;    

  


    EEGStruct.data = EEG;

    EEG = eeg_checkset(EEGStruct);

    % steps that apply to all data
    EEG = sprep.line_filter(EEG, linenoise, false);

          % *** Remove DC shift
    EEG.data = filtfilt(DC_filter_num, DC_filter_den, double(EEG.data'))';

        % Down-sample
    EEG = pop_resample(EEG, srateDwn);

    % cut out EMG
        EMG = pop_select(EEG, 'channel', ndxEMG);

% lowpass filt EEG and EOG
  EEG = pop_eegfiltnew(EEG, [], 30);

    EOG = pop_select(EEG, 'channel', ndxEOG);
  EEG = pop_select(EEG, 'channel', ndxEEG);


    % highpass 
    EEG = sprep.highpass_eeg(EEG, 0.5, 0.25);
    EOG = sprep.highpass_eeg(EOG, 0.25, .01);
    EMG = sprep.highpass_eeg(EMG, 18, 10);

    % merge data again
    EEG.data(end+1:end+2, :) = EOG.data;
    EEG.data(end+1, :) = EMG.data;


    % *** Edit and save EEG structure ***
    EEG.rawfile     = Filename;                     % Store file path
    EEG.chanlocs    = readlocs('chans_scoring.loc'); % Channel labels
            
    % Save EEG as single
    EEG.data  = single(EEG.data);
    EEG.times = single(EEG.times);

    % Save EEG       
    savename = [extractBefore(Filename, '.mat'), '_scoringfile.mat'];
    save(fullfile(Destination, savename), 'EEG');        
 