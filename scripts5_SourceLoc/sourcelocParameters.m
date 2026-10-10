function Parameters = sourcelocParameters()
% Parameters for the REM source localization pilot. Snipes, 2026.
% Input folders checked on the Windows network drive on 2026-10-10.


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% get common parameters across all scripts

Path = fullfile(extractBefore(fileparts(mfilename('fullpath')), 'iota-demographics'), 'iota-demographics');

if ~exist('commonParameters.m', 'file')
    addpath(Path)
end

Parameters = commonParameters();


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Locations

Core = 'Z:\HBN - E\KISPISleep'; % KISPI EEG, scoring, and scripts2 artifact masks.
MetadataCore = 'Z:\Fortuna\NIN_Processed'; % Combined scripts4 peak metadata, including KISPI.

Parameters.Paths.UncleanEEG = fullfile(Core, 'Preprocessed', 'Specparam', 'MAT');
Parameters.Paths.Artefacts = fullfile(Core, 'Final', 'Artefacts');
Parameters.Paths.MetadataFolder = fullfile(MetadataCore, 'Metadata');
Parameters.Paths.Metadata = fullfile(MetadataCore, 'Metadata', 'AllMetadata.csv');
Parameters.Paths.Cache = fullfile(MetadataCore, 'Cache', 'Demographics_Power');
Parameters.Paths.SourceLoc = fullfile(Core, 'Processed', 'SourceLoc');

% Template assets supplied with FieldTrip; replace these paths if needed.
FieldTripFolder = fileparts(which('ft_defaults'));
Parameters.Paths.TemplateModel = fullfile(FieldTripFolder, 'template', 'headmodel', 'standard_bem.mat');
Parameters.Paths.Atlas = fullfile(FieldTripFolder, 'template', 'atlas', 'aal', 'ROI_MNI_V4.nii');
Parameters.Paths.NormalSurface = fullfile(FieldTripFolder, 'template', 'sourcemodel', 'cortex_5124.surf.gii');
Parameters.Paths.InflatedSurface = '';
Parameters.Paths.ReferenceCode = '';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Recording selection

Parameters.Selection.Lab = 'KISPI';
Parameters.Selection.AgeRange = [18 30];
Parameters.Selection.MinIotaAmplitude = 0.3;
Parameters.Selection.MaxParticipants = 10;
Parameters.REM.ScoringIndex = 1;
Parameters.REM.MinMinutes = 20;
Parameters.REM.MaxMinutes = 30;
Parameters.REM.MaxChannelsToInterpolate = 10;
Parameters.REM.CleanChannelProportion = .5;
Parameters.REM.FilterPaddingSeconds = 20;
Parameters.ArtefactLabels = {'Muscle', 'Big', 'Flat', 'Unplugged'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% ICA

Parameters.RunICA = false;
Parameters.ICA.HighPassFilter = 2;
Parameters.ICA.Stopband = 1;
Parameters.ICA.ArtefactTypes = {'Eye', 'Heart', 'Muscle'};

if Parameters.RunICA
    ProcessingLabel = 'ICA';
else
    ProcessingLabel = 'NoICA';
end

% Each stage reads and writes only the selected processing branch.
Parameters.ProcessingLabel = ProcessingLabel;
Parameters.Paths.CleanREM = fullfile(Parameters.Paths.SourceLoc, ProcessingLabel, 'CleanREM');
Parameters.Paths.SourceReconstruction = fullfile(Parameters.Paths.SourceLoc, ProcessingLabel, 'SourceReconstruction');
Parameters.Paths.SourcePower = fullfile(Parameters.Paths.SourceLoc, ProcessingLabel, 'SourcePower');
Parameters.Paths.ParcelPower = fullfile(Parameters.Paths.SourceLoc, ProcessingLabel, 'ParcelPower');
Parameters.Paths.Results = fullfile(Parameters.Paths.SourceLoc, ProcessingLabel, 'Results');


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Source analysis

Parameters.Source.Method = 'lcmv';
Parameters.Source.Regularization = '10%'; % Stern starting value; validate on EEG.
Parameters.Source.CovarianceFrequencyRange = Parameters.FOOOF.FrequencyRange;
Parameters.Source.FixedOrientation = true;
Parameters.Source.ElectrodeUnit = ''; % Set to the actual units of EEG.chanlocs.
Parameters.Source.ElectrodeTransform = []; % Explicit electrode to MNI-mm transform, if available.
Parameters.Source.AlignmentFile = fullfile(Parameters.Paths.SourceLoc, 'EGI128_AlignedElectrodes.mat');
Parameters.Source.CovarianceHighPass = 2;
Parameters.Source.CovarianceFilterType = 'but';
Parameters.Source.CovarianceFilterOrder = 4;
Parameters.Source.CovarianceFilterDirection = 'twopass';
Parameters.Source.LeadfieldRank = 3; % Three EEG dipole orientations.
Parameters.Source.RankTolerance = 1e-6;
Parameters.Source.AtlasMaxDistance = 5;
Parameters.Source.ExcludedParcelLabels = {'Cerebel', 'Vermis', ...
    'Thalamus', 'Caudate', 'Putamen', 'Pallidum'};
Parameters.Source.InflationSteps = Inf; % SPM automatic inflation; display only.

% Use the scalp REM custom bands for every parcel in each recording.
Parameters.CustomBands.ScoringLabel = 'R';

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Source maps

Parameters.SourceMaps.TopAreas = 10;
Parameters.PlotProps.Manuscript.Figure.Width = 30;
Parameters.PlotProps.Manuscript.Figure.Height = 14;
Parameters.PlotProps.Manuscript.SourceMaps.Colormap = parula(256);
Parameters.PlotProps.Manuscript.SourceMaps.MissingColor = [.75 .75 .75];
Parameters.PlotProps.Manuscript.SourceMaps.TitleFontSize = 9;
Parameters.PlotProps.Manuscript.SourceMaps.ColorPaddingFraction = .05;
Parameters.PlotProps.Manuscript.SourceMaps.MinColorPadding = .01;
Parameters.PlotProps.Manuscript.SourceMaps.ViewNames = {'Left lateral', 'Left medial', ...
    'Right lateral', 'Right medial', 'Dorsal', 'Ventral'};
Parameters.PlotProps.Manuscript.SourceMaps.ViewAngles = [-90 0; 90 0; 90 0; -90 0; 0 90; 0 -90];
Parameters.PlotProps.Manuscript.SourceMaps.ViewHemispheres = [1 1 2 2 0 0];

end
