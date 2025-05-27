function Parameters = commonParameters()
% here, all the parameters that are in common across all the subscripts can
% get saved.

Parameters = struct();

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% locations


% add all function subfolders to path
scriptDir = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(scriptDir, 'functions')));

% check if packages needed for this script are present
check_packages({'eeglab', 'chART', 'cycy', 'oscip'})


