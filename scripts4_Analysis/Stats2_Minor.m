% These are all the little statistics that are mentioned throughout the
% paper

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;


StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, false, 'Sessions');

load(fullfile(CacheDir, 'CyclePeriodicActivity.mat'), 'AllCycleData')
AllCycleData = adjust_metadata(AllCycleData, false);

%%%%%%%%%%%%%%%%%%%%
%%% Section 3.1 Iota as a marker of REM sleep
section_header('3.1 Iota as a marker of REM sleep')


%% 
disp('____basic peak properties_____')

%%% correlate wake and rem iota peak
WFreq = MetadataUnique.W_PeakFrequency_Iota;
RFreq = MetadataUnique.R_PeakFrequency_Iota;
ValidWR = isfinite(WFreq) & isfinite(RFreq);
[rWR, pWR] = corr(WFreq(ValidWR), RFreq(ValidWR));
FragWRCorr = corr_fragment(rWR, pWR, nnz(ValidWR));
fprintf('Wake vs REM iota peak frequency correlation (between-subjects):\n  %s\n', FragWRCorr);

%%% ICC of all data
IotaMatrix = [MetadataNight1.R_PeakFrequency_Iota, MetadataNight2.R_PeakFrequency_Iota];
IotaMatrix(any(isnan(IotaMatrix), 2), :) = [];
[iccIota, lowIota, upIota] = ICC(IotaMatrix, 'A-1', .05);
FragICCIota = icc_fragment(iccIota, [lowIota, upIota]);

SigmaMatrix = [MetadataNight1.N2_PeakFrequency_Sigma, MetadataNight2.N2_PeakFrequency_Sigma];
SigmaMatrix(any(isnan(SigmaMatrix), 2), :) = [];
[iccSigma, lowSigma, upSigma] = ICC(SigmaMatrix, 'A-1', .05);
FragICCSigma = icc_fragment(iccSigma, [lowSigma, upSigma]);
fprintf('ICC across two sessions, REM iota peak frequency:\n  %s\n', FragICCIota);
fprintf('ICC across two sessions, N2 sigma peak frequency (reference):\n  %s\n', FragICCSigma);

% CLAUDETODO: after all the text is displayed, save the command window text
% as a txt in the stats folder.


%% 


disp('____Custom power vs REM duration by age_____')

AllCycleData(AllCycleData.R_PeakAmplitude_Iota < AmplitudeThreshold, :) = [];


Keep = AllCycleData.Age <=20;
[r, p ] = corr(AllCycleData.REMDur(Keep), AllCycleData.CustomPower_Iota(Keep), 'Rows','complete');
disp(['kid', num2str(r), ' ', num2str(p)])


Keep = AllCycleData.Age >20 & AllCycleData.Age <=40;
[r, p ] = corr(AllCycleData.REMDur(Keep), AllCycleData.CustomPower_Iota(Keep), 'Rows','complete');
disp([ 'mid', num2str(r), ' ', num2str(p)])


Keep = AllCycleData.Age >40;
[r, p ] = corr(AllCycleData.REMDur(Keep), AllCycleData.CustomPower_Iota(Keep), 'Rows','complete');
disp([ 'old' num2str(r), ' ', num2str(p)])

% CLAUDETODO use your function to display the r and p values, make the
% string nice, use better labels