clear
clc
close all



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Bands = Parameters.Bands;

ResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));


load(fullfile(CacheDir, CacheWholeNightName), 'Metadata')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Figure 4


figure('Units','centimeters','Position',[0 0 28 20])

Grid = [2 3];

Space = chART.sub_plot([], Grid, [1 1], [1 2], true, 'A', PlotProps);
Filepath = fullfile(Paths.Processed, "Specparam", 'EPISL', 'P188_EPISL_Session1.mat');
load(Filepath, 'PeriodicPower', 'Scoring', 'ScoringIndexes', 'FrequenciesPeriodic', 'Artefacts', 'Chanlocs', 'Time')
PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
Power = squeeze(mean(PeriodicPower(labels2indexes(Channels, Chanlocs), :, :), 1, 'omitnan'));

    CustomBands = oscip.utils.bandtable2struct(Metadata(RecordingIdx, :), Bands, ScoringLabels, []);
    BandPower = oscip.average.power_bands(PeriodicPower, CustomBands(REMStageIdx), FrequenciesPeriodic);

    AverageBandPower = nan(nBands, size(BandPower, 2));
    for BandIdx = 1:nBands
        BandChannels = labels2indexes(Channels.(BandLabels{BandIdx}), Chanlocs);
        AverageBandPower(BandIdx, :) = mean(BandPower(BandChannels, :, BandIdx), 1, 'omitnan');
    end


Grid = [2 2];