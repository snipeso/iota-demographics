% Start fresh
clear
close all
clc

Parameters = kispiPrepParameters();
srateDwn = Parameters.NewSampleRate;
LowPassFilter = Parameters.LowPassFilter;
Destination = 'L:\Somnus-Data\Data01\AllSleep';
refresh = false;


%%%%%%%%%%%%%
%%% Locations

% using handwritten paths because I'm never going to get the source data
% from any other location. I swear I do better in later code

% Dataset = 'Rebound';
% MaxDepth = 10;
% folders = dir('L:\Somnus-Data\Data01\ReboundSL\data\EGI\*\*\sleep\\NSfilter\**');


Dataset = 'EmoReact';
folders = dir('L:\Somnus-Data\Data01\EmoReact\children\EGI\sleep\Netstation and raw files\controls\*\**');
MaxDepth = 11;



% Dataset = 'Synhom';
% folders = dir('L:\Somnus-Data\Data01\Synhom\EGI\sleep\Netstation and raw files\*\**');
% MaxDepth = 9;

% Dataset = 'BMSSL';
% folders = dir('L:\Somnus-Data\Data01\BMS_SL\data\EGI\*\*\sleep\\netstat_filter\**');
% MaxDepth = 10;

% Dataset = 'Providence';
% folders = dir('L:\Somnus-Data\Data01\Providence\EGI\sleep\Netstation and raw files\*\**');
% MaxDepth = 8;

% Dataset = 'EPISL';
% folders = dir('L:\Somnus-Data\Data01\Providence\EGI\sleep\Netstation and raw files\*\**');
% folders = dir('L:\Somnus-Data\Data01\EPISL\Data\*\EGI\newEGI01filt\*\sleep');
% MaxDepth = 10;

% Dataset = 'SleepLearning';
% folders = dir('L:\Somnus-Data\Data01\Sleep and Learning\EGI\sleep\Netstation and raw files\*\*\**');
% MaxDepth = 9;

% Dataset = 'BMSAdults';
% folders = dir('L:\Somnus-Data\Data01\BMS\adults\data\EGI\*\*\sleep');
% MaxDepth = 10;


% Dataset = 'BMS';
% folders = dir('L:\Somnus-Data\Data01\BMS\children\data\EGI\*\*\sleep');
% MaxDepth = 10;

% Dataset = 'DreamModulation';
% folders = dir('L:\Somnus-Data\Data01\DreamModulation\Data\EGI\mff_raw\*\*\**');
% MaxDepth = 9;


savepath  = fullfile(Destination, Dataset);

% Create path if not yet present
if ~isfolder(savepath)
    mkdir(savepath);
end

folders = folders([folders.isdir]);
folders = {folders.folder}';
folders = unique(folders); % Remove dublicates
% folders = folders(~contains(folders, 'longmat_average_ref')); % Remove folders containing this string


%%%%%%%%%
%%% Names

% *** ID of the output file (subject ID usually)
ID = cellfun(@(x) strsplit(x, '\'), folders, 'Uni', 0);
Remove = cell2mat(cellfun(@(x) size(x, 2), ID, 'UniformOutput', false))~= MaxDepth;
ID(Remove) = [];
folders(Remove) = [];

if contains(Dataset, 'Providence')
    ID = cellfun(@(x) x{8}, ID, 'Uni', 0); % for Providence
elseif contains(Dataset, 'EPISL')
    ID =  cellfun(@(x) [x{9}, '_' x{6}], ID, 'Uni', 0);
elseif contains(Dataset, 'SleepLearning')
    ID =  cellfun(@(x) [x{8}, '_' x{9}], ID, 'Uni', 0);
elseif  contains(Dataset, {'DreamModulation', 'BMS',  'Synhom'})
    ID = cellfun(@(x) [x{8} '_' x{9}], ID, 'Uni', 0);
elseif  contains(Dataset, 'EmoReact')
     ID =  cellfun(@(x) [x{10}, '_' x{11}], ID, 'Uni', 0);
else
    ID = cellfun(@(x) [x{7} '_' x{8}], ID, 'Uni', 0);
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% load and resave data

%%% *** Loop through folders ***

for inight = 1:numel(folders)

    % Participant ID
    ID_i = ID{inight};

    % *** Import raw folders ***
    t1      = tic;
    EEG     = [];
    files   = dir(fullfile(folders{inight}, '*.raw'));
    if isempty(files)
        continue
    end

    savename = [ID_i '_EEG_200Hz.mat'];
    if ~refresh && exist(fullfile(savepath, savename), 'file')
        disp(['Already did ', savename])
        continue
    else
        fprintf('\n\nProcessing %s', ID_i)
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

    EEG = pop_eegfiltnew(EEG, [], LowPassFilter);

    % Down-sample
    EEG = pop_resample(EEG, srateDwn);

    % *** Edit and save EEG structure ***
    EEG.rawfile     = filename;                 % Store file path
    EEG.chanlocs    = readlocs('chans129.loc'); % Channel labels % TODO find locs file
    EEG.date        = datetime('today');                     % Log the date

    % Save EEG as single
    EEG.data  = single(EEG.data);
    EEG.times = single(EEG.times);

    % Save EEG
    save(fullfile(savepath, savename), 'EEG', '-v7.3');
    clear EEG
end