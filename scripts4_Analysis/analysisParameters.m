function Parameters = analysisParameters()
% these are the analysis parameters for iota demographics. Snipes, 2026.


%%% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


%%% locations

Core = 'Z:\Fortuna\NIN_Processed';

Parameters.Paths.Processed = fullfile(Core, 'Processed');
Parameters.Paths.Results = fullfile('D:\Dropbox\Research\Publications and Presentations\Sleep\Papers\IotaDemographics\Figures\MATLAB');
Parameters.Paths.SourcePower = fullfile(Core, 'Processed', 'Specparam');
Parameters.Paths.SourceEEG = fullfile(Core, 'Preprocessed', 'Specparam', 'MAT');
Parameters.Paths.Core = Core;
Parameters.Paths.MetadataFolder = fullfile(Core, 'Metadata');
Parameters.Paths.Metadata = fullfile(Core, 'Metadata', 'AllMetadata.csv');

Parameters.Paths.Cache = check_folder(fullfile(Core, 'Cache', 'Demographics_Power'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%% analysis parameters
Parameters.MinPeakProminance = .01;
Parameters.MinPeakDistance = 1;
Parameters.HarmonicsRange = 1; % Hz tolerance for classifying a peak as a harmonic (used in Analysis1_DetectAverageStagePeaks)
Parameters.SplitBandwidthValue = 6;
Parameters.AmplitudeThreshold = 0.3;
Parameters.AgeBins = [6 12 20 30 55 70.1];

Parameters.PlotProps.Manuscript.Figure.Width = 25;