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
load(fullfile(CacheDir, CacheName), 'CycleData', 'Metadata')

% CycleData(CycleData.R_PeakAmplitude_Iota < .2, :) = [];
BW = CycleData.R_PeakBandwidth_Iota > 6;
CycleData.Bandwidth = repmat({'Narrow'}, size(CycleData, 1), 1);
CycleData.Bandwidth(BW) = repmat({'Broad'}, nnz(BW), 1);
CycleData(CycleData.R_PeakFrequency_Iota<27, :) = [];


%% set up stats table
clc

OutcomeVariable  ='CustomPower_Iota';
RandomEffects = '+ (1|ParticipantUnique) + (1|ParticipantUnique:SessionUnique)';

MetadataStat = CycleData;
MetadataStat(isnan(MetadataStat.(OutcomeVariable)), :) = [];
MetadataStat = make_categorical(MetadataStat, 'Bandwidth', {'Broad', 'Narrow'});
[~, ~, MetadataStat.SessionUnique] = unique(MetadataStat.SessionUnique);
MetadataStat.SessionUnique = categorical(MetadataStat.SessionUnique);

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