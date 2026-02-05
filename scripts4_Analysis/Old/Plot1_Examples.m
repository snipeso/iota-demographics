
clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

CacheName = 'PeriodicParameters.mat';
load(fullfile(CacheDir, CacheName), 'AllPeriodicPeaks', 'Metadata', ...
    'ScoringIndexes', 'ScoringLabels', 'Bands', 'Chanlocs', 'PeriodicTopographies')

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};
AllPeriodicPeaks.Group(strcmp(AllPeriodicPeaks.Group, 'control')) = {'HC'};


%%% paths
ResultsFolder = fullfile(Paths.Results, 'Examples');
if ~exist(ResultsFolder,'dir')
    mkdir(ResultsFolder)
end


%%
SessionLabels = {'W1', 'W2'};
Sessions = {'Session1', 'Session2'};


% Path = fullfile(Paths.Processed, "Specparam/", "ssmd/",'ssmd0108_ssmd_Session1.mat' );
% example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
% legend off
% ylim([0 .75])
% chART.save_figure('example_old_iota.svg', ResultsFolder, PlotProps)

Path = fullfile(Paths.Processed, "Specparam/", "wrap/",'wrap0031_wrap_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off
% ylim([0 .75])
chART.save_figure('example_old_iota.svg', ResultsFolder, PlotProps)

%%
Path = fullfile(Paths.Processed, "Specparam/", "ssmd/",'ssmd0151_ssmd_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off
ylim([0 .75])
chART.save_figure('example_old_noiota.svg', ResultsFolder, PlotProps)

%%
Path = fullfile(Paths.Processed, "Specparam/", "BMS/",'P044_BMS_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off
chART.save_figure('example_betaiota.svg', ResultsFolder, PlotProps)


%%

Path = fullfile(Paths.Processed, "Specparam/", "BMS/",'P066_BMS_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
chART.save_figure('example_high.svg', ResultsFolder, PlotProps)

Path = fullfile(Paths.Processed, "Specparam/", "BMS/",'P048_BMS_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off
chART.save_figure('example_medium.svg', ResultsFolder, PlotProps)

Path = fullfile(Paths.Processed, "Specparam/", "BMS/",'P038_BMS_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off

chART.save_figure('example_low.svg', ResultsFolder, PlotProps)

Path = fullfile(Paths.Processed, "Specparam/", "BMSSL/",'P091_BMSSL_Session1.mat' );
example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)
legend off
chART.save_figure('example_none.svg', ResultsFolder, PlotProps)

%%

Repeats = unique(Metadata.Participant(ismember(Metadata.Session, [3, 4]) & strcmp(Metadata.Dataset, 'SleepLearning')));


for ParticipantIdx = 1:numel(Repeats)
    Path = fullfile(Paths.Processed, "Specparam/", "SleepLearning/",[Repeats{ParticipantIdx}, '_SleepLearning_Session1.mat']);
    Sessions = {'Session1', 'Session2', 'Session3', 'Session4'};
    example_multi_sessions(Path, PlotProps, Parameters, Sessions, {'Y1-W1', 'Y1-W2', 'Y2', 'Y3'})
    chART.save_figure(['examplelongitudinal_', Repeats{ParticipantIdx}, '.svg'], ResultsFolder, PlotProps)
end

%%

MetaRepeats = Metadata(ismember(Metadata.Participant, Repeats), :);
MetaRepeats = sortrows(MetaRepeats, 'Session', 'ascend');
IotaOverTime = nan(numel(Repeats), 4);

for ParticipantIdx = 1:numel(Repeats)
    for SessionIdx = 1:4
        Iota = MetaRepeats.R_PeakAmplitude_Iota(strcmp(MetaRepeats.Participant, Repeats{ParticipantIdx}) & MetaRepeats.Session==SessionIdx);
        if isempty(Iota)
            continue
        end
        IotaOverTime(ParticipantIdx, SessionIdx) = Iota;
    end
end


%% bandwidth by age

clc
PlotProps = Parameters.PlotProps.Manuscript;

Path = fullfile(Paths.Processed, "Specparam/", "vici/",'vici0033_vici_Session1.mat' );
example_N2_R(Path, PlotProps, Parameters)
chART.save_figure('example_Old.svg', ResultsFolder, PlotProps)
disp(Metadata.Age(strcmp(Metadata.Participant, 'vici0033')))

Path = fullfile(Paths.Processed, "Specparam/", "ercp/",'ercp0004_ercp_Session2.mat' );
example_N2_R(Path, PlotProps, Parameters)
chART.save_figure('example_mid.svg', ResultsFolder, PlotProps)
disp(Metadata.Age(strcmp(Metadata.Participant, 'ercp0004')))

%%
Path = fullfile(Paths.Processed, "Specparam/", "wrap/",'wrap0032_wrap_Session1.mat' );
example_N2_R(Path, PlotProps, Parameters)
axis tight
chART.save_figure('example_doubleold.svg', ResultsFolder, PlotProps)

disp(Metadata.Age(strcmp(Metadata.Participant, 'wrap0032')))

%%
Path = fullfile(Paths.Processed, "Specparam/", "Synhom/",'P278_Synhom_Session1.mat' );
example_N2_R(Path, PlotProps, Parameters)
chART.save_figure('example_young.svg', ResultsFolder, PlotProps)
disp(Metadata.Age(strcmp(Metadata.Participant, 'P278')))





function example_multi_sessions(Path, PlotProps, Parameters, Sessions, SessionLabels)

if ~exist('SessionLabels', 'var')
    SessionLabels = Sessions;
end
% Colors = chART.utils.resize_colormap(PlotProps.Color.Maps.Linear, 5);

Colors = chART.color_picker(7, 'rainbow');
Colors = Colors([1, 3, 5, 7], :);

MinEpochs = 20;
LW = 3;
figure('Units','centimeters', 'Position',[0 0 8 7])
hold on

for SessionIdx = 1:numel(Sessions)

    PathSession = replace(Path, 'Session1', Sessions{SessionIdx});

    if exist(PathSession, 'file')
        load(PathSession, 'PeriodicPower', 'FrequenciesPeriodic', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts')
    else
        continue
    end

    RMChannels = labels2indexes(unique([Parameters.Channels.innerEdge, Parameters.Channels.outerEdge, 129]), Chanlocs);
    DataCells = polish_data({PeriodicPower}, Artefacts, RMChannels);
    PeriodicPower = DataCells{1};

    StagePower = oscip.utils.average_stages(PeriodicPower, Scoring, ScoringIndexes, MinEpochs);

    plot(FrequenciesPeriodic, StagePower(5, :), 'LineWidth',LW, 'Color',Colors(SessionIdx, :), 'DisplayName', SessionLabels{SessionIdx})
end
legend
set(legend, 'itemtokensize', [10 10])
chART.set_axis_properties(PlotProps)
box off
axis tight
xlabel('Frequency (Hz)')
ylabel('Log power')
ylim([-0.03 .5])
end



function example_N2_R(Path, PlotProps, Parameters)
load(Path, 'PeriodicPower', 'FrequenciesPeriodic', 'Scoring', 'ScoringIndexes', 'Chanlocs', 'Artefacts')

MinEpochs = 20;

RMChannels = labels2indexes([Parameters.Channels.Edge, 129], Chanlocs);
DataCells = polish_data({PeriodicPower}, Artefacts, RMChannels);
PeriodicPower = DataCells{1};

StagePower = oscip.utils.average_stages(PeriodicPower, Scoring, ScoringIndexes, MinEpochs);

LW = 3;
figure('Units','centimeters', 'Position',[0 0 8 7])

hold on
plot(FrequenciesPeriodic, StagePower(2, :), 'LineWidth',LW, 'Color',chART.color_picker(1, '', 'blue'))
plot(FrequenciesPeriodic, StagePower(5, :), 'LineWidth',LW, 'Color',chART.color_picker(1, '', 'yellow'))
legend({'N2', 'R'})
set(legend, 'itemtokensize', [10 10])
chART.set_axis_properties(PlotProps)
box off
axis tight
xlabel('Frequency (Hz)')
ylabel('Log power')
ylim([-.1 .7])
end
