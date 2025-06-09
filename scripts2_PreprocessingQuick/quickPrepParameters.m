function Parameters = quickPrepParameters(Lab)

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


switch Lab
    case 'KISPI'
        Core = 'E:\Sleep';
        Parameters.EpochLength = 20;
        NotEEG = [49 56 107 113 126 127];
    case 'Bern'
        Core = '';
    case 'NIN'
        Core = 'E:\data_nin';
        Parameters.EpochLength = 30;
        NotEEG = [49 56 107 113 126 127]; % same just to make things easier
    otherwise
        error('Inexisting Lab')
end

%%% locations
Parameters.Datasets = Parameters.Datasets.(Lab);
Parameters.Filenames = Parameters.Filenames.(Lab);

Parameters.Paths.Metadata = fullfile(Core, 'Metadata');
Parameters.Paths.Preprocessed = fullfile(Core, 'Preprocessed');
Parameters.Paths.UncleanEEG = fullfile(Parameters.Paths.Preprocessed, 'Specparam', 'MAT');
Parameters.Paths.Processed = fullfile(Core, 'Processed', 'QuickOscip');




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


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% EEG info

Channels = struct();

Channels.NotEEG = NotEEG;

Parameters.Channels = Channels;