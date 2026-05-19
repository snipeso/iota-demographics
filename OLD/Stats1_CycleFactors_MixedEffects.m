% Mixed-effects model selection for iota cycle power. Tests whether to retain
% the three-way interaction (Bandwidth × CycleIdx × REMDur), whether Age
% improves model fit, and whether peak amplitude moderates the bandwidth effects.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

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

% significant, so keep age


%% include iota peak amplitude?


clc
formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur + Bandwidth:CycleIdx:R_PeakAmplitude_Iota + Bandwidth:REMDur:R_PeakAmplitude_Iota + CycleIdx:REMDur:R_PeakAmplitude_Iota + R_PeakAmplitude_Iota', RandomEffects];
Model1 = fitlme(MetadataStat, formula, 'FitMethod','ML');

formula = [OutcomeVariable, ' ~ Age+ Bandwidth*CycleIdx*REMDur + R_PeakAmplitude_Iota', RandomEffects];
Model2 = fitlme(MetadataStat, formula, 'FitMethod','ML');

compare(Model2, Model1)

disp(Model1)

% highly significant, so again, moderating with peak amplitude is helpful