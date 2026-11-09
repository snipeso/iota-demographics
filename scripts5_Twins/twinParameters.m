function Parameters = twinParameters()

Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();

Paths = struct();

% Core = 'D:\Data\Twins\';
Core = 'Z:\LSM - F\Twins';
% Core = '/Users/sophia/Documents/Data/Twins/';
Paths.Power = fullfile(Core, 'Raw', 'spectra');
Paths.Scoring = fullfile(Core, 'Raw', 'stages');
Paths.Assembled = check_folder(fullfile(Core, 'Raw', 'assembled'));
Paths.Specparam = check_folder(fullfile(Core, 'Processed', 'Specparam'));
Paths.Metadata = fullfile(Core, 'Metadata');
Paths.Cache = check_folder(fullfile(Core, 'Cache'));
Paths.Results = 'D:\Dropbox\Research\Publications and Presentations\Sleep\Papers\IotaDemographics\Figures\MATLAB\Twins';
Paths.Stats = fullfile(Paths.Results, 'Stats');
Parameters.Paths = Paths;

Parameters.EpochLength = Parameters.EpochLengths.Bern;

%%%%%%%%%%%%%%
%%% Twin-specific settings (shared values come from commonParameters)

Parameters.Channels.Remove = [20 56 22 52 29 34 44 49 59 60]; % edge/non-EEG channels for the twins cap
