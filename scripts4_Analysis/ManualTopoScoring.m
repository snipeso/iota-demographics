%%% GUI for sorting topographies

Parameters = analysisParameters();
Paths = Parameters.Paths;
CSV = 'TopoTypesManual.csv';

GUICache = 'GuiCache.mat';

Metadata = readtable(fullfile(Paths.Core, 'Metadata', CSV));

CacheDir = Paths.Cache;
CacheName = 'Topographies.mat';
load(fullfile(CacheDir, CacheName),  'Bands', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'Chanlocs', ...
    'CustomTopographies')

CacheName = 'AllStagePeaksByBand.mat';
load(fullfile(CacheDir, CacheName), 'Top10ChannelsREMBands', 'AllPeriodicPeaks', 'AllPeriodicSpectra', 'FrequenciesPeriodic')




%%% graphic:
% make a figure 30 x 30 cm, with one large panel plotting the current
% topography, then to the right plot the spectra using the plot_iota_peak
% function currently saved in Analysis2 (move to a seperate script inside
% functions/plots). Then at the bottom, have 10 figures. if the GUICACHE is
% empty, then these slots will just have empty plots. above each plot is
% the title, a number from 1 to 10. Once the first example with that number
% is selected, it will be plotted in its respective slot. 
% The figure being plotted is from CustomToopgraphies. This is a recording
% x channel x stage x band matrix. I need you to use
% chART.plot.eeglab_topoplot for this, selecting the 5th stage and 5th band
% for a given recording. same for AllPeriodicSpectra.

% GUI mechanics:
% the gui works that the user is shown the first recording's topography and
% spectra. They then press the number 1-10. If the user then presses enter,
% this number gets saved to the Metadata csv (update the actual csv file,
% not just the Matlab variable) under the column TopoType. Once they press
% enter, the next figure is shown. If the user doesnt press enter, they can
% also type out the letter "D", which gets saved as the number 2 to the
% column nPeaks. If the user presses "E", then this will be the new default
% topography plot for that category, in the bottom row of figures. The
% index for the example figure will be saved in the GUI cache, which will
% also keep track of the last figure plotted in case the gui gets closed or
% things crash.
% % If the user presses enter without having first typed out a
% number or a letter, then it will just continue to the next plot without
% saving anything. If they press any other character, then a warning
% appears in the editor that its incorrect input. THere should be a number
% field in the gui allowing the user to skip ahead to any recording row
% they want. There should also be a button that skips to the last inputted
% type (the default is 0, and since some get skipped, you cant just go to
% the skipped ones). 