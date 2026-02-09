function Parameters = smartPrepParameters()

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();

Core = 'G:\MDD_Corinne';

Parameters.Paths.RawEEG = fullfile(Core, 'RAW');
Parameters.Paths.Metadata = fullfile(Core, 'Metadata');
Parameters.Paths.Preprocessed = fullfile(Core, 'Preprocessed');

Parameters.Sessions = {'session1', 'session2'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters.NewSampleRate = 200; % Hz
Parameters.LowPassFilter = 50; % Hz

Channels = struct();

Channels.OuterOuterEdge = [247, 251, 256, 91, 102, 111, 120, 133, 145, 165, ...
    174, 187, 199, 208, 216, 229, 233, 237, 243, 246, 255, 82, 92, 209, 217, ...
    228, 236, 240, 242, 245, 241, 239, 235, 238, 258:265];


Parameters.Channels = Channels;