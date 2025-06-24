function Parameters = commonParameters()
% here, all the parameters that are in common across all the subscripts can
% get saved.

Parameters = struct();

Parameters.Datasets.KISPI = { 'EPISL', ...
    'SleepLearning', 'Providence', 'ADHD', 'Synhom', 'EmoReact', ...
    'BMS', 'BMSAdults', 'BMSSL', 'BMSSLmemo',  'Rebound'};

Parameters.Datasets.NIN = {'ercp', 'ssmd', 'vici', 'wrap'};

Parameters.Labs = fieldnames(Parameters.Datasets);

for Lab = Parameters.Labs
    Parameters.Datasets.All = cat(2, Parameters.Datasets.(Lab{1}));
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% locations


% add all function subfolders to path
scriptDir = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(scriptDir, 'functions')));

% check if packages needed for this script are present
check_packages({'eeglab', 'chART', 'cycy', 'oscip'})


Paths = struct();

Parameters.Paths = Paths;

Filenames = struct();

Filenames.NIN.Metadata = 'Metadata_NIN.csv';
Filenames.KISPI.Metadata = 'Metadata_Children_Sleep.csv';

Parameters.Filenames = Filenames;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Labels

Parameters.Labels.ScoringLabels = {'N3', 'N2', 'N1', 'W', 'R'};
Parameters.Labels.ScoringIndexes = -3:1;

