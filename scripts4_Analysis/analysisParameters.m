function Parameters = analysisParameters()
% these are the analysis parameters for iota demographics. Snipes, 2026.


%%% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


%%% locations

% Core = 'E:\Sleep\';
Core = 'F:\data_nin\';
Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile(Core, 'Results');

Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');
Parameters.Paths.Cache = check_folder(fullfile(Core, 'Cache', 'Demographics_Power'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%% analysis parameters
Parameters.IotaThresholds = [-inf .02 .2 .4 .8 inf];
Parameters.IotaBinLabels = {'Noise', 'Microscopic', 'Small', 'Unambiguous', 'Outsized'};
Parameters.MinPeakProminance = .02;
Parameters.MinPeakDistance = 1;
Parameters.MinStageMinutes = 10;

% Parameters.PlotProps.Manuscript = Parameters.PlotProps.Powerpoint;