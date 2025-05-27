% Start fresh
clearvars; 
close all;
clc;

% Run configuration
run('configuration.m')

% *** Loop through folders ***

for inight = [83]%1:numel(folders)

    % Participant ID
    ID_i = ID{inight};
    fprintf('\n\nProcessing %s', ID_i)

    % *** Import raw folders ***
    t1      = tic;
    EEG     = [];    
    files   = dir(fullfile(folders{inight}, '*.raw'));
    if isempty(files)
        continue
    end

    % Loop through raw files
    for ifile = 1:numel(files)
        filepath = files(ifile).folder;  % Path to file
        filename = files(ifile).name;    % Name of file
        if strcmp(filename(1), '.')
            continue
        end

        % Import the actual file
        fprintf('\nImport %s', filename)
        if numel(files) == 1
            [EEG, srateOrig]    = readEGI(fullfile(filepath, filename),[1:129]);
        else
            [EEG_1h, srateOrig] = readEGI(fullfile(filepath, filename), [1:129]);
            EEG                 = [EEG, EEG_1h];
            clear EEG_1h
        end
    end
            
    % Make EEG Structure
    EEG = makeEEG(EEG, srateOrig); 

    
    
    EEG = pop_eegfiltnew(EEG, [], 50);

    % Down-sample
    EEG = pop_resample(EEG, srateDwn);

    % *** Edit and save EEG structure ***
    EEG.rawfile     = filename;                 % Store file path
    EEG.chanlocs    = readlocs('chans129.loc'); % Channel labels
    EEG.date        = date;                     % Log the date   
            
    % Save EEG as single
    EEG.data  = single(EEG.data);
    EEG.times = single(EEG.times);

    % Save EEG       
    savename = [ID_i '_EEG_200Hz.mat'];
    save(fullfile(savepath, savename), 'EEG', '-v7.3');      
    clear EEG
end