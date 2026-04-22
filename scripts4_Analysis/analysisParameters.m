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
Core = 'D:\Data\NIN_Processed';
% Core = 'D:\Data\KISPISleep';
% Core = 'G:\data_nin\';
Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile('D:\Dropbox\Research\Publications and Presentations\Sleep\Papers\IotaDemographics\Figures\MATLAB');
Parameters.Paths.SourcePower = fullfile(Core, 'Processed', 'Specparam');

Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');
Parameters.Paths.Cache = check_folder(fullfile(Core, 'Cache', 'Demographics_Power'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%% analysis parameters
Parameters.IotaThresholds = [-inf .1 .3 inf ];
Parameters.IotaBinLabels = {'< 0.01', '0.01-0.1', '0.1-0.3', '0.3-0.8', '> 0.8'};
Parameters.AmplitudeColors = flip(chART.color_picker([1, 3], '', 'pink'));
Parameters.MinPeakProminance = .02;
Parameters.MinPeakDistance = 1;
Parameters.HarmonicsRange = 1; % Hz tolerance for classifying a peak as a harmonic
Parameters.SplitBandwidthValue = 6;
% Parameters.AmplitudeThreshold = 0.3;
Parameters.AmplitudeThreshold = 0.2;

% Parameters.PlotProps.Manuscript = Parameters.PlotProps.Powerpoint;

Parameters.Channels.Delta = [ 7 106 13 31 30 80 112 6 29 105 ]; % CLAUDETODO: this is legacy stuff, make sure its not used anywhere else in the code. Instead, custom band channels calcualted in Analysis2 should be used as in Analysis3 
Parameters.Channels.Theta = [ 75 76 71 83 7 106 84 72 77 70 ];
Parameters.Channels.Alpha = [ 84 71 76 91 66 90 77 72 75 59 ];
Parameters.Channels.Sigma = [ 51 50 97 59 58 91 98 92 52 102 ];
Parameters.Channels.Beta = [ 123 116 124 117 34 27 118 28 24 20 ];
Parameters.Channels.Iota = [ 123 124 117 118 27 3 24 116 28 4 ];
Parameters.Channels.Gamma = [ 123 27 124 3 117 4 24 28 2 116 ];

Parameters.DullFactor = 0.7;
Parameters.BrightFactor = 1.5;
