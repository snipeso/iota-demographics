

load('E:\Sleep\Cache\iota-demographics\PeriodicParameters_redux_nin.mat')

nRows = size(Metadata, 1);
Metadata.Condition = repmat({""}, nRows, 1);
Metadata.Subgroup =  repmat(5, nRows, 1);
Metadata_Nin = Metadata;

nRows = size(AllPeriodicPeaks, 1);
AllPeriodicPeaks.Condition =  repmat({""}, nRows, 1);
AllPeriodicPeaks.Subgroup =  repmat(5, nRows, 1);
AllPeriodicPeaks_Nin = AllPeriodicPeaks;
PeriodicTopographies_Nin = PeriodicTopographies;


load('E:\Sleep\Cache\iota-demographics\PeriodicParameters_redux.mat')

Metadata_Nin(:, setdiff(Metadata_Nin.Properties.VariableNames, Metadata.Properties.VariableNames)) = [];
Metadata = cat(1, Metadata, Metadata_Nin);

AllPeriodicPeaks_Nin(:,  setdiff(AllPeriodicPeaks_Nin.Properties.VariableNames, AllPeriodicPeaks.Properties.VariableNames)) = [];
AllPeriodicPeaks = cat(1, AllPeriodicPeaks, AllPeriodicPeaks_Nin);
PeriodicTopographies = cat(1, PeriodicTopographies, PeriodicTopographies_Nin);


save('E:\Sleep\Cache\iota-demographics\PeriodicParameters_full.mat', 'AllPeriodicPeaks', 'PeriodicTopographies', 'Bands', 'Chanlocs', 'Metadata', 'ScoringIndexes','ScoringLabels')
