% Configuration Template File
%
% Set parameters here that will be used in all other scripts. This script
% will be called at the beginning of the others scripts so that you only
% need to set the variables here. They will be used for both sleep scoring
% and artifact rejection.
%
% Note that the configuration file will not be pushed to the repository.
% You can keep a unique configuration file on each PC in case you work from
% several PCs. Like this, once you pull new updates, your paths definded
% here still exist.
%
% How it works:
% Copy this file and call it "configuration.m". Set the variables to your
% need. For the script prepare_for_scoringhero_micromet.m and prepare_for_scoringhero.m
% you need to define:

% srateDwn   = fequency you want to downsample (default 125 Hz)
% ID         = Cell containg all the ID of the paricipatns you want to preprocess
% eeglabpath = path to your local eeglab
% savepath   = Folder you want to save the generated scoring Files
% folders    = Folders you want to preprocess (containing the raw Files)
%
% *************************************************************************

% *** Variables
srateDwn    = 200;  % Sampling rate after down-sampling

% *** Paths
eeglabpath  = 'L:\Somnus-Data\User\Sven_Leach\PostDoc\Scripts\eeglab2023.0';

% Dataset = 'Rebound';
% MaxDepth = 10;
% folders = dir('L:\Somnus-Data\Data01\ReboundSL\data\EGI\*\*\sleep\\NSfilter\**');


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

Dataset = 'SleepLearning';
folders = dir('L:\Somnus-Data\Data01\Sleep and Learning\EGI\sleep\Netstation and raw files\*\*\**');
MaxDepth = 9;
% 
% Dataset = 'BMSAdults';
% folders = dir('L:\Somnus-Data\Data01\BMS\adults\data\EGI\*\*\sleep');
% MaxDepth = 10;


% Dataset = 'BMS';
% folders = dir('L:\Somnus-Data\Data01\BMS\children\data\EGI\*\*\sleep');
% MaxDepth = 10;



% Dataset = 'DreamModulation';
% folders = dir('L:\Somnus-Data\Data01\DreamModulation\Data\EGI\mff_raw\*\*\**');
% MaxDepth = 9;

savepath  = fullfile('L:\Somnus-Data\Data01\AllSleep', Dataset);


% *** .Raw files to import
% Folders should be a cell containg all the folders you want to preporcess.
% Within each folder, Matlab looks for all .raw files. Either allocate your
% folders manually, or do it automatically

% *** Manual folder allocation
%folders = {...
%    'L:\Somnus-Data\Data01\EPISL_2023\Data\Epilepsy_Kids_2023\EPISL_MU_03'...
%     L:\Somnus-Data\Data01\EPISL_2023\Data\Epilepsy_Kids_2023\EPISL_MU_04'};

% *** Automatic folder allocation
% folders = dir('L:\Somnus-Data\Data01\ADHD\EGI\sleep\Netstation and raw files\**');


% folders = dir('L:\Somnus-Data\Data01\Providence\EGI\sleep\Netstation and raw files\*\**');

folders = folders([folders.isdir]);
folders = {folders.folder}';
folders = unique(folders); % Remove dublicates
% folders = folders(~contains(folders, 'longmat_average_ref')); % Remove folders containing this string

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
elseif  contains(Dataset, {'DreamModulation', 'BMS'})
        ID = cellfun(@(x) [x{8} '_' x{9}], ID, 'Uni', 0);
else
    ID = cellfun(@(x) [x{7} '_' x{8}], ID, 'Uni', 0);
end

% *************************************************************************
% Add paths
addpath('functions')
addpath('locfiles')

% Start EEGLAB once
addpath(eeglabpath)
addedpaths = strsplit(path(), pathsep); % All paths in Matlab's set path
if ~any(cellfun(@(x) contains(x, fullfile(eeglabpath , 'plugins')), addedpaths))

    % Checks if EEGLAB has previously been called in this session. If not,
    % call EEGLAB and close the pop-up window.
    eeglab; close;
end

% Create path if not yet present
if ~isdir(savepath)
    mkdir(savepath);
end



