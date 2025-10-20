function Parameters = twinParameters()

Parameters = commonParameters();

Paths = struct();

Core = 'D:\Data\Twins\';
Paths.power = fullfile(Core, 'Raw', 'spectra');
Paths.scoring = fullfile(Core, 'Raw', 'stages');
Paths.assembled = check_folder(fullfile(Core, 'Raw', 'assembled'));
Paths.specparam = check_folder(fullfile(Core, 'Processed', 'Specparam'));
Paths.metadata = fullfile('D:\Data\Twins\Raw\filelist_Twins.xls');
Paths.results = check_folder(fullfile(Core, 'Results'));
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

Bands = struct();
Bands.Theta = [4 8];
Bands.Alpha = [8 12];
Bands.Sigma = [12 16];
Bands.Beta = [16 25];
Bands.Iota = [25 37];
Bands.Gamma = [37 45];

Parameters.Bands = Bands;

Parameters.ScoringLabels =  {'N3', 'N2', 'N1', 'W', 'R'};
Parameters.ScoringIndexes = -3:1;

Parameters.PlotProps.Manuscript = chART.load_plot_properties({ 'Manuscript', 'Iota'});
