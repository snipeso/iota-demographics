function Parameters = analysisParameters()

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


% Core = 'E:\Sleep\';
Core = 'F:\data_nin\';
Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile(Core, 'Results');

Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');
Parameters.Paths.Cache = check_folder(fullfile(Core, 'Cache'));



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


EEG_Channels = struct();
EEG_Channels.Edge = [1 8 14 17 21 25 32 128 38 44 43 48 63 68 73 81 88 94 99 120 119 114 121 125];
EEG_Channels.InnerEdge = [57 64 69 74 82 89 95 100 32 1 38 44 121 114];
EEG_Channels.NotEdge = 1:128;
EEG_Channels.NotEdge(unique([EEG_Channels.Edge, EEG_Channels.InnerEdge])) = []; % TEMP, maybe some old code breaks, but eventually should just have MainEEG
EEG_Channels.MainEEG = EEG_Channels.NotEdge; 
Parameters.Channels = EEG_Channels;

% TODO cleanup
Parameters.Channels.NotEEG = [49 56 107 113 126 127];
Parameters.Channels.OuterEdge = [1 8 14 17 21 25 32 128 38 44 43 48 63 68 73 81 88 94 99 120 119 114 121 125];
Parameters.Channels.InnerEdge = [57 64 69 74 82 89 95 100 32 1 38 44 121 114];
Parameters.Channels.CoreEEG = 1:128;
Parameters.Channels.CoreEEG(unique([Parameters.Channels.OuterEdge, Parameters.Channels.InnerEdge, Parameters.Channels.NotEEG])) = [];



Parameters.IotaThresholds = [-inf .02 .2 .4 .8 inf];
Parameters.IotaBinLabels = {'Noise', 'Microscopic', 'Small', 'Unambiguous', 'Outsized'};
