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
Core = 'Z:\Data\NIN_Processed';
% Core = 'D:\Data\KISPISleep';
% Core = 'G:\data_nin\';
Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile('D:\Dropbox\Research\Publications and Presentations\Sleep\Papers\IotaDemographics\Figures\MATLAB');
Parameters.Paths.SourcePower = fullfile(Core, 'Processed', 'Specparam');
Parameters.Paths.SourceEEG = fullfile(Core, 'Preprocessed', 'Specparam', 'MAT');
Parameters.Paths.Core = Core;
Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');
Parameters.Paths.Cache = check_folder(fullfile(Core, 'Cache', 'Demographics_Power'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%% analysis parameters
Parameters.IotaThresholds = [-inf 0.1 .3 inf ];
Parameters.IotaBinLabels = { '< 0.1',  '0.1-0.3', '> 0.3'};
Parameters.AmplitudeColors = [[.8 .8 .8]; flip(chART.color_picker([1, numel(Parameters.IotaThresholds)-1], '', 'pink'))];
Parameters.Colors.IotaPatch = chART.color_picker(1, '', 'pink');
Parameters.MinPeakProminance = .02;
Parameters.MinPeakDistance = 1;
Parameters.HarmonicsRange = 1; % Hz tolerance for classifying a peak as a harmonic (used in Analysis1_DetectAverageStagePeaks)
Parameters.SplitBandwidthValue = 6;
Parameters.PreferSession2 = true;
Parameters.AmplitudeThreshold = 0.3;
Parameters.AgeBins = [0 12 20 30 55 70.1];

% Parameters.PlotProps.Manuscript = Parameters.PlotProps.Powerpoint;

Parameters.DullFactor = 0.7;
Parameters.BrightFactor = 1.5;

Parameters.PlotProps.Manuscript.Figure.Width = 25;

Parameters.Channels.Iota = [ 123 124 117 118 27 3 24 116 28 4 ];