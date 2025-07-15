function [Bursts, BurstClusters] = quick_iota_detection(EEG)

RunParallelBurstDetection = false; % true for faster processing; but set to false if crashes due to out of memory


EEGOld = EEG;
EEG = pop_eegfiltnew(EEG, 14, []);

Idx = 1; % (ignore, this is to make it easier to skip some when debugging)

% relies on shape but low other criteria; gets most of the bursts (in the
% paper, this is referred to as criteria set 1, because it uses the most
% criteria, so was good for an initial explanation).
CriteriaSets(Idx).PeriodNeg = true;
% CriteriaSets(Idx).PeriodConsistency = .8;
% CriteriaSets(Idx).AmplitudeConsistency = .4;
CriteriaSets(Idx).FlankConsistency = .5;
CriteriaSets(Idx).ShapeConsistency = .2;
CriteriaSets(Idx).MonotonicityInTime = .9;
CriteriaSets(Idx).MonotonicityInAmplitude = .9;
CriteriaSets(Idx).MinCyclesPerBurst = 5;

MinClusteringFrequencyRange = 1; % to cluster bursts across channels
% Bands.BetaLowest = [15 19];
% Bands.BetaLower = [17 21];
% Bands.BetaLow = [19 23];
% Bands.Beta = [21 25];
% Bands.BetaHigh = [23 27];
% Bands.IotaLow = [25 29];
% Bands.Iota = [27 31];
% Bands.IotaHigh = [29 33];
% Bands.GammaLow = [31 35];
% Bands.Gamma = [33 37];

Bands.BetaLow = [15 21];
Bands.Beta = [18 24];
Bands.BetaHigh = [21 27];
Bands.IotaLow = [24 30];
Bands.Iota = [27 33];
Bands.IotaHigh = [30 36];
Bands.GammaLow = [33 39];
% Bands.Gamma = [36 42];

% any timepoints marked as bad (optional for later if we want)
KeepTimepoints = ones(1, size(EEG.data, 2));

% filter data into narrowbands
EEGNarrowbands = cycy.filter_eeg_narrowbands(EEG, Bands);


%%% apply burst detection

Bursts = cycy.detect_bursts_all_channels(EEG, EEGNarrowbands, Bands, ...
    CriteriaSets, RunParallelBurstDetection, KeepTimepoints);

% aggregate bursts into clusters across channels (not really used)
BurstClusters = cycy.aggregate_bursts_into_clusters(Bursts, EEG, MinClusteringFrequencyRange);

BurstClusters([BurstClusters.ClusterNChannels]<4) = [];

% remove from Bursts all bursts that didn't make it into a cluster (means it was only in one channel)
ClusteredBurstIndexes = unique([BurstClusters.ClusterBurstsIdx]);
Bursts = Bursts(ClusteredBurstIndexes);

Bursts = cycy.average_cycles(Bursts, {'Amplitude', 'PeriodPos', 'PeriodNeg'});
BurstClusters = cycy.average_cycles(BurstClusters, {'ClusterFrequency', 'ClusterAmplitude'});

for BurstIdx = 1:numel(BurstClusters)
    BurstClusters(BurstIdx).FrequencyVariability = std(1./BurstClusters(BurstIdx).PeriodNeg);
    BurstClusters(BurstIdx).AmplitudeVariability = std(1./BurstClusters(BurstIdx).Amplitude);
end

cycy.plot.plot_all_bursts(EEG, 20, BurstClusters, 'Band');