% Complete twin pipeline. Run individual sections to resume partway through.
% For the shared 10-minute stage minimum alone, start at "Analysis".
% Prep scripts currently have Refresh = true and rebuild existing outputs.
addpath(fileparts(mfilename('fullpath')))

%% Assemble precomputed spectra and scoring
Prep1_AssembleData

%% Specparam and artefact rejection
Prep2_Oscip

%% Analysis: stage spectra, peaks, and topographies
Analysis1_Twins

%% Methods: demographics and sleep tables
Methods1_Data

%% Statistics and text for the paper
Results6_Twins

%% Main and supplementary figures
Figure6_Twins
