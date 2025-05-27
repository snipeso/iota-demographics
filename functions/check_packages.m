function check_packages(ListOfPackages)
% this a little script for my code that checks if all the packages are
% loaded in the computer

% EEGLAB
if contains('eeglab', ListOfPackages)
    if ~exist('eeglab', 'file')
        error('Missing EEGLAB path')
    end
elseif ~exist('topoplot', 'file')
    eeglab
end


% my packages
if contains('oscip', ListOfPackages)
    try oscip.findme; catch; error('oscip not found');end
end

if contains('chART', ListOfPackages)
    try chART.findme; catch; error('chART not found');end
end

if contains('cycy', ListOfPackages)
    try cycy.findme; catch; error('cycy (Matcycle) not found');end
end

clc