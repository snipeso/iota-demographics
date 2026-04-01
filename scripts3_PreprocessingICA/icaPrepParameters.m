function Parameters = icaPrepParameters(Lab)

% get common parameters across all scripts
Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


switch Lab
    case 'KISPI'
%         Core = 'E:\Sleep';
Core = 'I:\Sleep';
        Parameters.EpochLength = 20;
    case 'Bern'
        Core = '';
    case 'NIN'
        Core = 'G:\data_nin';
        Parameters.EpochLength = 30;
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
Parameters.Paths.ICAPreprocessed = fullfile(Core, 'Preprocessed', 'ICASources');
Parameters.Paths.Artefacts  = fullfile(Core, 'Final', 'Artefacts');
Parameters.Paths.ICAProcessed = Parameters.Paths.ICAPreprocessed;
Parameters.Paths.Final = fullfile(Core, 'Final', 'SourceLoc_119ch');


if ~exist(Parameters.Paths.ICAPreprocessed, 'dir')
    mkdir(Parameters.Paths.ICAPreprocessed)
end

if ~exist(Parameters.Paths.Final, 'dir')
    mkdir(Parameters.Paths.Final)
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% EEG info

notSourceLoc = [Parameters.Channels.notEEG, 48, 119, 17];

Parameters.Channels.SourceLocChannels = 1:128;
Parameters.Channels.SourceLocChannels(notSourceLoc) = [];

Parameters.MinChannelData = 30; % minutes
Parameters.MinGap = 1; % minutes
Parameters.MinTimeSleepCycles = 10; % minutes
Parameters.MaxChannelsToInterpolate = 20;

end
