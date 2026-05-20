function Parameters = commonParameters()
% here, all the parameters that are in common across all the subscripts can
% get saved.


Parameters = struct();

%%% dataset information
Parameters.Datasets.KISPI = { 'SleepLearning', 'Rebound', ...
     'ADHD', 'Synhom', 'EmoReact', ...
    'BMS', 'BMSAdults', 'BMSSL', 'BMSSLmemo',  'EPISL'};

Parameters.Datasets.NIN = {'ercp', 'ssmd', 'vici', 'wrap'};
% Parameters.Datasets.Providence = {'Providence'};
Parameters.Datasets.SMART = {'SMART'};

Parameters.Labs = fieldnames(Parameters.Datasets)';
Parameters.Datasets.All = {};
for Lab = Parameters.Labs
    Parameters.Datasets.All = cat(2,  Parameters.Datasets.All, Parameters.Datasets.(Lab{1}));
end

Parameters.EpochLengths.Providence = 20;
Parameters.LineNoise.Providence = 60;

for Dataset = Parameters.Datasets.KISPI
    Parameters.EpochLengths.(Dataset{1}) = 20;
    Parameters.LineNoise.(Dataset{1}) = 50;
end

for Dataset = Parameters.Datasets.NIN
    Parameters.EpochLengths.(Dataset{1}) = 30;
    Parameters.LineNoise.(Dataset{1}) = 50;
end

for Dataset = Parameters.Datasets.SMART
    Parameters.EpochLengths.(Dataset{1}) = 30;
    Parameters.LineNoise.(Dataset{1}) = 50;
end

% Parameters.LineNoise = 50; % TODO: track down when used, because providence is 60 Hz


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% locations

% add all function subfolders to path
scriptDir = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(scriptDir, 'functions')));

% check if packages needed for this script are present
check_packages({'eeglab', 'chART', 'cycy', 'oscip'})

% Core = 'E:\Sleep\';
Core = 'I:\Sleep';

Paths = struct();
Paths.Cache = fullfile(Core, 'Cache', 'iota-demographics');

Parameters.Paths = Paths;

Filenames = struct();

Filenames.NIN.Metadata = 'Metadata_NIN.csv';
Filenames.KISPI.Metadata = 'Metadata_Children_Sleep.csv';
Filenames.Providence.Metadata = 'Metadata_Children_Sleep.csv';
Filenames.SMART.Metadata = ''; %TODO
Parameters.Filenames = Filenames;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Labels

Parameters.Labels.ScoringLabels = {'N3', 'N2', 'N1', 'W', 'R'};
Parameters.Labels.ScoringIndexes = -3:1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters.Welch.WindowLength = 4;
Parameters.Welch.Overlap = .5;

Parameters.FOOOF.FrequencyRange = [2 45]; % frequencies over which to fit the model
Parameters.FOOOF.MeanSmoothSpan = 2;
Parameters.FOOOF.MedianSmoothSpan = 3;
Parameters.FOOOF.MaxError = .10;
Parameters.FOOOF.MinRSquared = .98;
Parameters.FOOOF.peak_width_limits = [.5 20];
Parameters.FOOOF.ExponentVarianceThreshold = 0.6;
Parameters.FOOOF.zResidualThreshold = 10; % how many z-scores away from the correlation line between exponents and offsets can a datapoint be before removed


Parameters.FOOOF.RangeExponents = [0 4];
Parameters.FOOOF.RangeOffsets = [-1 5];

Bands = struct();
% Bands.Delta = [0.5 4];
Bands.Theta = [4 8];
Bands.Alpha = [8 12];
Bands.Sigma = [12 16];
Bands.Beta = [16 25];
Bands.Iota = [25 40];
% Bands.Gamma = [35 45];

Parameters.Bands = Bands;

%%% Thresholds
Parameters.MinTime = 2*60; % minimum file duration in seconds required after preprocessing
Parameters.MinChannels = 90; % minimum number of channels after preprocessing
Parameters.MinStageMinutes = 10;

%%% Plotting parameters
Parameters.PlotProps.Manuscript = chART.load_plot_properties({ 'Manuscript', 'Iota'});
Parameters.PlotProps.Powerpoint = chART.load_plot_properties({ 'Powerpoint', 'Iota'});

%%% Statistics
Stats = struct();
Stats.ANOVA.ES = 'eta2';
Stats.ANOVA.nBoot = 2000;
Stats.ANOVA.pValue = 'pValueGG';
Stats.ttest.nBoot = 2000;
Stats.ttest.dep = 'pdep'; % use 'dep' for ERPs, pdep for power
Stats.UnpairedVartype = 'equal'; % 'equal' or 'unequal'; passed to ttest2 for unpaired t-tests
Stats.Alpha = .05;
Stats.Trend = .1;
Stats.Paired.ES = 'hedgesg';
Parameters.Stats = Stats;


%%% Channels
Parameters.Channels.notEEG = [49, 56, 107, 113, 126, 127];
Parameters.Channels.EEG = 1:128;
Parameters.Channels.EEG(Parameters.Channels.notEEG) = [];

Parameters.Channels.outerEdge = [1 8 14 17 21 25 32 128 38 44 43 48 63 68 73 81 88 94 99 120 119 114 121 125];
Parameters.Channels.innerEdge = [57 64 69 74 82 89 95 100 32 1 38 44 121 114];
Parameters.Channels.coreEEG = 1:128;
Parameters.Channels.coreEEG(unique([Parameters.Channels.outerEdge, Parameters.Channels.innerEdge, Parameters.Channels.notEEG])) = [];



