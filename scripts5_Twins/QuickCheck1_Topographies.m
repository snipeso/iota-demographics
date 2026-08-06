% UNUSED: visual QC export only; it does not generate a V2.2 result or statistic.
clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Parameters

Parameters = twinParameters();
Paths = Parameters.Paths;
Destination = Paths.Results;
DestinationTopos = check_folder(fullfile(Paths.Results, 'IndividualTopographies'));
Source = Paths.Specparam;
PlotProps = Parameters.PlotProps.Manuscript;
Bands = Parameters.Bands;

Metadata = readtable(fullfile(Destination, 'TwinSpecparam.csv'));

load('chanLocs.mat', 'eloc')


for FileIdx = 1:size(Metadata, 1)
    File = [Metadata.File{FileIdx}, '.mat'];
    load(fullfile(Source, File), 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'ScoringIndexes', 'ScoringLabels')
    PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
    all_sleep_topos(PeriodicPower, FrequenciesPeriodic, Scoring, ScoringIndexes, ScoringLabels, eloc, Bands, PlotProps)
    chART.save_figure([Metadata.File{FileIdx}, '_Topo.png'], DestinationTopos, PlotProps)
end
