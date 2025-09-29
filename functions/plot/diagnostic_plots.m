function diagnostic_plots(PeriodicPower, FrequenciesPeriodic, Time, EpochLength, ...
    Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, ...
    AllArtefacts, ArtefactLabels, File, Destination)
% diagnostic_plots(PeriodicPower, FrequenciesPeriodic, Time, EpochLength, Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, AllArtefacts, ArtefactLabels, File, Destination) - Generate diagnostic visualization plots
%
% DESCRIPTION: Creates comprehensive diagnostic plots for EEG preprocessing
% quality control. Generates temporal and frequency overviews, artifact
% summaries, and data quality visualizations for individual participants.
%
% INPUTS:
%   PeriodicPower - matrix, periodic spectral power [channels x frequencies x epochs]
%   FrequenciesPeriodic - array, frequency bins for periodic power
%   Time - array, timestamps for each epoch
%   EpochLength - numeric, epoch duration in seconds
%   Exponents - matrix, aperiodic slope estimates [channels x epochs]
%   PeriodicPeaks - cell array, detected spectral peaks
%   Artefacts - logical matrix, final artifact decisions [channels x epochs]
%   Scoring - array, sleep stage scores
%   ScoringIndexes - array, numeric sleep stage indices
%   ScoringLabels - cell array, sleep stage labels
%   AllArtefacts - cell array, individual artifact detection results
%   ArtefactLabels - cell array, artifact type names
%   File - string, participant filename for plot titles
%   Destination - string, output directory for saved plots
%
% OUTPUTS: None (saves plots to specified destination)
%
% from episl-preprocessing, by Sophia Snipes, 2025

PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
Exponents = sprep.remove_artefacts(Exponents, Artefacts);
PeriodicPeaks = sprep.remove_artefacts(PeriodicPeaks, Artefacts);

oscip.plot.temporal_overview(squeeze(mean(PeriodicPower,1, 'omitnan')), ...
    FrequenciesPeriodic, EpochLength, Scoring, ScoringIndexes, ScoringLabels, Exponents, [], [])
chART.save_figure(replace(['Timecourse_', File], '.mat', '.png'), Destination)


Transparancy = 0.2;
DotSize = 5;
oscip.plot.frequency_overview(PeriodicPower, FrequenciesPeriodic, PeriodicPeaks, ...
    Scoring, ScoringIndexes, ScoringLabels, DotSize, Transparancy, false, false)
chART.save_figure(replace(['Frequency_', File], '.mat', '.png'), Destination)

sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, Destination, ['Artefacts', File]);

figure
imagesc( Time, 1:123, Artefacts)
chART.save_figure(replace(['SimpleArtefacts_', File], '.mat', '.png'), Destination)