clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

%%% paths
ResultsFolder = fullfile(Paths.Results, 'AllPeaks');
if ~exist(ResultsFolder,'dir')
    mkdir(ResultsFolder)
end


% load in analyses on preprocessed data
CacheName = 'PeriodicParameters_redux.mat';
load(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'Metadata', ...
    'ScoringIndexes', 'ScoringLabels', 'Bands')

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
AllPeriodicPeaks.Group(strcmp(AllPeriodicPeaks.Group, 'control')) = {'HC'};


%% who

disp(['Np = ', num2str(numel(unique(Metadata.Participant_unique)))])
disp(['Age range: ', num2str(min(Metadata.Age)), '-', num2str(max(Metadata.Age))])




%% session stability
[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);
disp(['Np with 2 sessions = ', num2str(numel(unique(Metadata1.Participant_unique)))])


[CM, ~] = confusionmat(~isnan(Metadata1.R_PeakFrequency_Iota), ~isnan(Metadata2.R_PeakFrequency_Iota));
kappa(CM)

%%
clc
[R, p] = corr(Metadata1.R_PeakFrequency_Iota, Metadata2.R_PeakFrequency_Iota, 'rows','pairwise');
disp(['Frequency R = ', num2str(R), '; p = ', num2str(p)])


[R, p] = corr(Metadata1.R_PeakProminance_Iota, Metadata2.R_PeakProminance_Iota, 'rows','pairwise');
disp(['Prominance R = ', num2str(R), '; p = ', num2str(p)])

[R, p] = corr(Metadata1.R_PeakAmplitude_Iota, Metadata2.R_PeakAmplitude_Iota, 'rows','pairwise');
disp(['Amplitude R = ', num2str(R), '; p = ', num2str(p)])


[R, p] = corr(Metadata1.R_PeakBandwidth_Iota, Metadata2.R_PeakBandwidth_Iota, 'rows','pairwise');
disp(['Bandwidth R = ', num2str(R), '; p = ', num2str(p)])


%% proportion by age
IotaKids = numel(unique(Metadata.Participant_unique(Metadata.Age<20 & ~isnan(Metadata.R_PeakFrequency_Iota))));
Kids = numel(unique(Metadata.Participant_unique(Metadata.Age<20)));
disp(['% iota  (<20) = ', num2str(IotaKids/Kids*100)])


IotaAdults = numel(unique(Metadata.Participant_unique(Metadata.Age>40 & ~isnan(Metadata.R_PeakFrequency_Iota))));
Adults = numel(unique(Metadata.Participant_unique(Metadata.Age>40)));
disp(['% iota  (>40) = ', num2str(IotaAdults/Adults*100)])


%%


MetadataUnique = Metadata(Metadata.Session==1, :);
clc
disp('Correlation with age')
[R, p] = corr(MetadataUnique.R_PeakFrequency_Iota, MetadataUnique.Age, 'rows','pairwise');
disp(['Frequency R = ', num2str(R), '; p = ', num2str(p)])


[R, p] = corr(MetadataUnique.R_PeakProminance_Iota,  MetadataUnique.Age, 'rows','pairwise');
disp(['Prominance R = ', num2str(R), '; p = ', num2str(p)])

[R, p] = corr(MetadataUnique.R_PeakAmplitude_Iota,  MetadataUnique.Age, 'rows','pairwise');
disp(['Amplitude R = ', num2str(R), '; p = ', num2str(p)])


[R, p] = corr(MetadataUnique.R_PeakBandwidth_Iota,  MetadataUnique.Age, 'rows','pairwise');
disp(['Bandwidth R = ', num2str(R), '; p = ', num2str(p)])


%%
clc
Kids = MetadataUnique(MetadataUnique.Age < 20, :);
YoungAdults = MetadataUnique(MetadataUnique.Age > 20 & MetadataUnique.Age < 40, :);
OldAdults = MetadataUnique(MetadataUnique.Age > 40, :);

BW = Kids.R_PeakBandwidth_Iota;
disp(['Kid BW: ', num2str(round(mean(BW, 'omitnan'), 1)), '±', num2str(round(std(BW, 'omitnan'), 1)), ' Hz'])


BW = YoungAdults.R_PeakBandwidth_Iota;
disp(['Young adult BW: ', num2str(round(mean(BW, 'omitnan'), 1)), '±', num2str(round(std(BW, 'omitnan'), 1)) , ' Hz'])

BW = OldAdults.R_PeakBandwidth_Iota;
disp(['OldAdults BW: ', num2str(round(mean(BW, 'omitnan'), 1)), '±', num2str(round(std(BW, 'omitnan'), 1)), ' Hz'])



