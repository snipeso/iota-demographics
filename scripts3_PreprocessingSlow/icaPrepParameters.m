function Parameters = icaPrepParameters(Lab)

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
        Core = 'G:\data_nin';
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
Parameters.Paths.QuickProcessed = fullfile(Core, 'Processed', 'QuickOscip_thresholds');
Parameters.Paths.ICAProcessed = fullfile(Core, 'Processed', 'ICASources');
Parameters.Paths.Final = fullfile(Core, 'Final', 'SourceLoc_119ch');

if ~exist(Parameters.Paths.Final, 'dir')
    mkdir(Parameters.Paths.Final)
end

if ~exist(Parameters.Paths.ICAProcessed, 'dir')
    mkdir(Parameters.Paths.ICAProcessed)
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% EEG info

notSourceLoc = [Parameters.Channels.notEEG, 48, 119, 17];

Parameters.Channels.SourceLocChannels = 1:128;
Parameters.Channels.SourceLocChannels(notSourceLoc) = [];