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
Parameters.Paths.Preprocessed = fullfile(Core, 'Preprocessed');
Parameters.Paths.UncleanEEG = fullfile(Parameters.Paths.Preprocessed, 'Specparam', 'MAT');
Parameters.Paths.Processed = fullfile(Core, 'Processed', 'Specparam');
Parameters.Paths.Artefacts = fullfile(Core, 'Final', 'Artefacts');

if ~exist(Parameters.Paths.Artefacts, 'dir')
    mkdir(Parameters.Paths.Artefacts)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% EEG info


Parameters.FOOOF = Parameters.ArtefactFOOOF;
