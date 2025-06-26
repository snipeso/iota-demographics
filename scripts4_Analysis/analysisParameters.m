function Parameters = analysisParameters()

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


% Core = 'E:\Sleep\';
Core = 'G:\data_nin\';
Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile(Core, 'Results');
Parameters.Paths.Cache = fullfile(Core, 'Cache', 'iota-demographics');
Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');
check_folder(Parameters.Paths.Cache)



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


EEG_Channels = struct();
EEG_Channels.Edge = [1 8 14 17 21 25 32 128 38 44 43 48 63 68 73 81 88 94 99 120 119 114 121 125, 49 56 107 113 126 127];
EEG_Channels.NotEdge = 1:128;
EEG_Channels.NotEdge(EEG_Channels.Edge) = [];
EEG_Channels.MainEEG = EEG_Channels.NotEdge; % TEMP; might make even more restricted channels


Parameters.Channels = EEG_Channels;



