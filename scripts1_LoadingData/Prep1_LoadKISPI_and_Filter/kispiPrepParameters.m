function Parameters = kispiPrepParameters()


% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demograhics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% location

Parameters.NewSampleRate = 200; % Hz
Parameters.LowPassFilter = 50; % Hz

