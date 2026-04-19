function Parameters = artiParameters(Lab)

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();

switch Lab
    case 'SMART'
        Core = 'G:\MDD_Corinne';
    case {'KISPI', 'Providence'}
        Core = 'F:\Sleep';
        Core = 'D:\Data\KISPISleep';
        Dataset = 'ADHD';
        % Core = 'I:\Sleep';
    case 'Bern'
        Core = '';
    case 'NIN'
        % Core = 'G:\data_nin';
        Dataset = 'ercp';
        Core = 'E:\NIN_TEMP';
    otherwise
        error('Inexisting Lab')
end

Parameters.EpochLength = Parameters.EpochLengths.(Dataset);

%%% locations
Parameters.Datasets = Parameters.Datasets.(Lab);
Parameters.Filenames = Parameters.Filenames.(Lab);
Parameters.Paths.Core = Core;
Parameters.Paths.Metadata = fullfile(Core, 'Metadata');
Parameters.Paths.Preprocessed = fullfile(Core, 'Preprocessed');
Parameters.Paths.UncleanEEG = fullfile(Parameters.Paths.Preprocessed, 'Specparam', 'MAT');
Parameters.Paths.Processed = fullfile(Core, 'Processed', 'Specparam');
Parameters.Paths.Artefacts = fullfile(Core, 'Final', 'Artefacts');

if ~exist(Parameters.Paths.Artefacts, 'dir')
    mkdir(Parameters.Paths.Artefacts)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% EEG info


Parameters.MinStageData = 5; % minutes
Parameters.MinChannelData = 30; % enough for at least 5 minutes of each stage plus some

Parameters.MinGap = 1;
Parameters.MinTimeSleepCycles = 10; % minutes; to define a sleep cycle, need at least these many minutes of NREM data
Parameters.MaxChannelsToInterpolate = 20; % only interpolate this many channels, but also if there's more than this, remove whole epoch

Parameters.Welch.WindowLength = 4;
Parameters.Welch.Overlap = .5;

Parameters.FOOOF.FrequencyRange = [2 45]; % frequencies over which to fit the model
Parameters.FOOOF.MeanSmoothSpan = 2;
Parameters.FOOOF.MedianSmoothSpan = 3;

Parameters.FOOOF.RangeExponents = [0.5 4.5];
Parameters.FOOOF.RangeOffsets = [-1 5];
Parameters.FOOOF.MaxError = .15;
Parameters.FOOOF.MinRSquared = .95;
Parameters.FOOOF.ExponentVarianceThreshold = 0.6;
Parameters.FOOOF.peak_width_limits = [.5 20];



Bands = struct();
Bands.Delta = [0.5 4];
Bands.Theta = [4 8];
Bands.Alpha = [8 12];
Bands.Sigma = [12 16];
Bands.Beta = [16 25];
Bands.Iota = [25 37];
Bands.Gamma = [37 45];

Parameters.Bands = Bands;




