function Parameters = kispiPrepParameters()


% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();

Core = 'E:\Sleep';

Parameters.Paths.Metadata = fullfile(Core, 'Metadata');


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% location

Parameters.NewSampleRate = 200; % Hz
Parameters.LowPassFilter = 50; % Hz

