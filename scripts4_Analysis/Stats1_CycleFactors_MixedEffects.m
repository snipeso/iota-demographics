% this script justifies splitting the dataset by amplitude

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
CacheDir = Paths.Cache;

PlotProps = Parameters.PlotProps.Manuscript;

%%% paths
ResultsFolder = check_folder(fullfile(Paths.Results, 'CyclePower'));

% load cycle-level output from Analysis3
CacheName = 'CyclePeriodicActivity.mat';
load(fullfile(CacheDir, CacheName), 'AllCycleData', 'Metadata')

Metadata = adjust_metadata(Metadata, true);
AllCycleData = adjust_metadata(AllCycleData, true);


%% set up stats table
clc

OutcomeVariable  ='CustomPower_Iota';
RandomEffects = '+ (1|Participant) + (1|Participant:RecordingIndex)';

MetadataStat = AllCycleData;
MetadataStat(isnan(MetadataStat.(OutcomeVariable)), :) = [];
MetadataStat.BandwidthLabels = categorical(MetadataStat.BandwidthLabels, {'Broad', 'Narrow'});
MetadataStat.Bandwidth = categorical(MetadataStat.Bandwidth);
MetadataStat.RecordingIndex = categorical(MetadataStat.RecordingIndex);

%% keep three way interaction?
clc
formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur', RandomEffects];
Model1 = fitlme(MetadataStat, formula, 'FitMethod','ML');

formula = [OutcomeVariable, ' ~ Age + Bandwidth + CycleIdx +REMDur + Bandwidth:CycleIdx + REMDur:Bandwidth + REMDur:CycleIdx', RandomEffects];
Model2 = fitlme(MetadataStat, formula, 'FitMethod','ML');

compare(Model2, Model1)

% significant, so keep full model



%% keep age

clc
formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur', RandomEffects];
Model1 = fitlme(MetadataStat, formula, 'FitMethod','ML');

formula = [OutcomeVariable, ' ~ Bandwidth*CycleIdx*REMDur', RandomEffects];
Model2 = fitlme(MetadataStat, formula, 'FitMethod','ML');

compare(Model2, Model1)
disp(Model1)

% signficiant, so keep age


%% include iota peak amplitude?


clc
formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur + Bandwidth:CycleIdx:R_PeakAmplitude_Iota + Bandwidth:REMDur:R_PeakAmplitude_Iota + Bandwidth:CycleIdx:R_PeakAmplitude_Iota + R_PeakAmplitude_Iota', RandomEffects];
Model1 = fitlme(MetadataStat, formula, 'FitMethod','ML');

formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur + R_PeakAmplitude_Iota', RandomEffects];
Model2 = fitlme(MetadataStat, formula, 'FitMethod','ML');

compare(Model2, Model1)

disp(Model1)

% highly significant, so again, moderating with peak amplitude is helpful