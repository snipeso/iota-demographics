function Parameters = twinParameters()

Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();

Paths = struct();

% Core = 'D:\Data\Twins\';
Core = 'Z:\Data\Twins';
% Core = '/Users/sophia/Documents/Data/Twins/';
Paths.core = Core;
Paths.power = fullfile(Core, 'Raw', 'spectra');
Paths.scoring = fullfile(Core, 'Raw', 'stages');
Paths.assembled = check_folder(fullfile(Core, 'Raw', 'assembled'));
Paths.specparam = check_folder(fullfile(Core, 'Processed', 'Specparam'));
Paths.Metadata = fullfile(Core, 'Metadata');
Paths.Cache = check_folder(fullfile(Core, 'Cache')); % CLAUDETODO: make these all uppercase, in line with the main scripts in scripts4
Paths.results = 'D:\Dropbox\Research\Publications and Presentations\Sleep\Papers\IotaDemographics\Figures\MATLAB\Twins';
Parameters.Paths = Paths;

Parameters.EpochLength = 30;

%%%%%%%%%%%%%%
%%% Preprocessing parameters

Parameters.MinStageData = 5; % minutes
Parameters.MinChannelData = 30; % enough for at least 5 minutes of each stage plus some
Parameters.MinGap = 1; % minute
Parameters.MinTimeSleepCycles = 10; % minutes; to define a sleep cycle, need at least these many minutes of NREM data
Parameters.MaxChannelsToInterpolate = 20; % only interpolate this many channels, but also if there's more than this, remove whole epoch


%%%%%%%%%%%%%%
%%% Analysis parameters

Parameters.Welch.WindowLength = 4;
Parameters.Welch.Overlap = .5;

Parameters.FOOOF.FrequencyRange = [2 45]; % frequencies over which to fit the model
Parameters.FOOOF.MeanSmoothSpan = 2;
Parameters.FOOOF.MedianSmoothSpan = 3;
Parameters.FOOOF.MaxError = .15;
Parameters.FOOOF.MinRSquared = .95;
Parameters.FOOOF.ExponentVarianceThreshold = 0.6;
Parameters.FOOOF.zResidualThreshold = 10; % how many z-scores away from the correlation line between exponents and offsets can a datapoint be before removed
Parameters.FOOOF.peak_width_limits = [.5 20];


Parameters.FOOOF.RangeExponents = [0.5 4];
Parameters.FOOOF.RangeOffsets = [-1 5];


Parameters.ScoringLabels =  {'N3', 'N2', 'N1', 'W', 'R'};
Parameters.ScoringIndexes = -3:1;

Parameters.Channels.Remove = [20 56 22 52 29 34 44 49 59 60]; % edge/non-EEG channels for the twins cap

Parameters.PlotProps.Manuscript = chART.load_plot_properties({ 'Manuscript', 'Iota'});
