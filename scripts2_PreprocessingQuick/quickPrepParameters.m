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
    case 'Bern'
        Core = '';
    case 'Amsterdam'
        Core = '';
        Parameters.EpochLength = 30;
    otherwise
        error('Inexisting Lab')
end

%%% locations
Parameters.Paths.Metadata = fullfile(Core, 'Metadata');
Parameters.Paths.Preprocessed = fullfile(Core, 'Preprocessed');
Parameters.Paths.UncleanEEG = fullfile(Parameters.Paths.Preprocessed, 'Specparam', 'MAT');
Parameters.Paths.Oscip = fullfile(Paths.Preprocessed, 'Specparam', 'Oscip');


Parameters.Datasets = Parameters.Datasets.(Lab);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters.Welch.WindowLength = 4;
Parameters.Welch.Overlap = .5;

Parameters.FOOOF.FrequencyRange = [3 45]; % frequencies over which to fit the model
Parameters.FOOOF.SmoothSpan = 3;
Parameters.FOOOF.MaxError = .10;
Parameters.FOOOF.MinRSquared = .97;
Parameters.FOOOF.peak_width_limits = [.5 20];
