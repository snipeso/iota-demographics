% Start fresh
% Define in the configuration file which folder you want to process. It
% will loop through all the folders you define there

clearvars; 
close all;
clc;

%%

run('configuration.m')
addpath('functions')
addpath('locfiles')

if ~isdir(savepath)
    mkdir(savepath); 
end 

% Start EEGLAB once
addpath(eeglabpath)
addedpaths = strsplit(path(), pathsep); % All paths in Matlab's set path
if ~any(cellfun(@(x) contains(x, fullfile(eeglabpath , 'plugins')), addedpaths))
    
    % Checks if EEGLAB has previously been called in this session. If not,
    % call EEGLAB and close the pop-up window.
    eeglab; close;
end


% Channels used for sleep scoring
channelscoring = [24 124 36 104 70 83 57 100 128 1 125 32 107 113];
%%%%              1   2   3   4  5  6  7  8   9  10 11 12 13  14


% f3    = 24;
% f4    = 124;
% c3    = 36;
% c4    = 104;
% o1    = 70;
% o2    = 83;
% a1    = 57;
% a2    = 100;
% eog1L = 128;
% eog1R = 1;
% eog2L = 125;
% eog2R = 32;
% emgL  = 107;
% emgR  = 113;


% *** Loop through folders ***
for inight = 1:numel(folders)
     ID_i = ID{inight};
     fprintf('\n\nProcessing %s', ID_i)

    % *** Import raw folders ***
    t1      = tic;
    EEG     = [];    
    files   = dir(fullfile(folders{inight}, '*.raw'));
    
    for ifile = 1:numel(files)
 
        % File path and name   
        filepath                = files(ifile).folder;
        filename                = files(ifile).name;

        % Import the actual file
        fprintf('\nImport %s', filename)
        if numel(files) == 1
            [EEG, srateOrig]     = readEGI(fullfile(filepath, filename),channelscoring);
        else
            [EEG_1h, srateOrig]  = readEGI(fullfile(filepath, filename), channelscoring);
            EEG = [EEG, EEG_1h];
            clear EEG_1h
        end
        clear filepath filename
    end

    filename  = files(1).name;

    fprintf('\nTime needed to import: %.2f s\n', toc(t1))


    % Only work with sleep scoring channels and re-reference to
    % contralateral mastoids (EEG), bipolar EOG and bioplar EMG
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

    % Make EEG Structure
    EEG = makeEEG(EEG, srateOrig); 
    
    % Build filters
    if inight == 1
        run('filterbank.m')
    end

    % *** Preprocessing ***
%     % Subtract the beginning of the signal so that it is closer to zero.
%     % improves filter performance according to https://doi.org/10.1016/j.neuron.2019.02.039
%     t1          = tic;
%     cutoff      = 0.37;                       % cut-off frequency of HP filter
%     times       = 1:round(1/0.37*srateOrig);  % 1/cut-off
%     EEG.data    = EEG.data - mean(EEG.data(:, times), 2);
%     plot(EEG.data(24,:), 'DisplayName', 'Mean subtracted');

    % *** Remove DC shift
    EEG.data = filtfilt(DC_filter_num, DC_filter_den, double(EEG.data'))';
    
    % *** Low-pass filter ***
    fprintf('LP Filter cut-off: %.2f\n', LoPassFilt.PassbandFrequency)                 
    EEG = firfilt(EEG, LoPassFilt.Coefficients, [], ndxEEG);     % EEG
    EEG = firfilt(EEG, LoPassFilt.Coefficients, [], ndxEOG);     % EOG
    EEG = firfilt(EEG, EMG_LoPassFilt.Coefficients, [], ndxEMG); % EMG

    % Notch filter
    EEG = firfilt(EEG, EMG_NotchFilt.Coefficients, [], ndxEMG);  % EMG

    % Down-sample
    EEG = pop_resample(EEG, srateDwn);

    % *** High-pass filter ***
    fprintf('HP Filter cut-off: %.2f\n', EEG_HiPassFilt.PassbandFrequency)                                   
    EEG            = firfilt(EEG, EEG_HiPassFilt.Coefficients, [], ndxEEG); % EEG
    EEG            = firfilt(EEG, EOG_HiPassFilt.Coefficients, [], ndxEOG); % EOG
    EEG            = firfilt(EEG, EMG_HiPassFilt.Coefficients, [], ndxEMG); % EMG
    fprintf('\nTime needed for filtering: %.2f s\n', toc(t1))

    % *** Edit and save EEG structure ***
    EEG.rawfile     = filename;                     % Store file path
    EEG.chanlocs    = readlocs('chans_scoring.loc'); % Channel labels
    EEG.date        = date;                         % Log the date   
            
    % Save EEG as single
    EEG.data  = single(EEG.data);
    EEG.times = single(EEG.times);

    % Save EEG       
    savename = [ID_i '_scoringfile.mat'];
    save(fullfile(savepath, savename), 'EEG');        

    clear EEG savename ID_i filename srateOrigFilt srateOrig files
end
