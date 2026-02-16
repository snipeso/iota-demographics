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

