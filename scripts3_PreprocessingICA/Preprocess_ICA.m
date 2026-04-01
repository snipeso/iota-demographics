% this script loads in the raw EEG data from Paths.UncleanEEG and the
% already detected artefacts from Paths.Artefacts, removes artefacts and
% then runs ICA to clean the EEG, saving the cleaned EEG

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% parameters

Lab = 'NIN';
% Lab = 'KISPI';
Refresh = false;
muscle
Parameters = icaPrepParameters(Lab);
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

ICAMinutes = [2 15];
ICAArtefactTypes = {'Eye', 'Heart', 'Muscle'};
MaxBadMuscleChannels = 10;

MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinChannelData;
MinEpochs = MinTime*60/EpochLength;
MinGapTime = Parameters.MinGap;
MinGapEpochs = MinGapTime*60/EpochLength;
MinTimeSleepCycles = Parameters.MinTimeSleepCycles;
EdgeChannels = unique([Channels.outerEdge, Channels.innerEdge]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};
    SourceEEG = fullfile(Paths.UncleanEEG, Dataset);
    SourceArtefacts = fullfile(Paths.Artefacts, Dataset);
    Destination = check_folder(fullfile(Paths.ICAPreprocessed, Dataset));
    LineNoise = Parameters.LineNoise.(Dataset);

    Files = oscip.list_filenames(SourceEEG);

    for FileIdx = 1:numel(Files)
        A = tic;
        File = Files{FileIdx};
        DestinationPath = fullfile(Destination, File);

        if exist(DestinationPath, 'file') && ~Refresh
            disp(['Already did ', File])
            continue
        end

        if ~exist(fullfile(SourceArtefacts, File), 'file')
            warning(['No artefact file for ', File])
            continue
        end

        load(fullfile(SourceEEG, File), 'EEG', 'Scoring', 'Time')
        KeepTime = struct();
        KeepTime.LoadEEG = toc(A);

        load(fullfile(SourceArtefacts, File), 'Artefacts', 'AllArtefacts', 'ArtefactLabels')

        EEG = select_eeg_channels(EEG, Channels.EEG, false);
        Chanlocs = EEG.chanlocs;

        if numel(Time) ~= numel(Scoring)
            Time = linspace(0, numel(Scoring)*EpochLength/60/60, numel(Scoring));
        end

        B = tic;
        EEG = sprep.line_filter(EEG, LineNoise, false);
        KeepTime.LineFilter = toc(B);

        C = tic;
        ActualArtefacts = sprep.merge_artefacts(AllArtefacts);
        Artefacts = remove_bad_epochs_and_channels(ActualArtefacts, EEG.chanlocs, ...
            MaxChannelsToInterpolate, MinEpochs, MinGapEpochs);
        KeepTime.PrepareArtefacts = toc(C);

        ICACachePath = fullfile(check_folder(fullfile(Paths.Cache, 'ICA', Dataset)), File);
        [EEG, EpochsNoICA, Artefacts, InterpolatedArtefacts, ActualArtefacts, KeepTime] = ...
            interpolate_and_run_ica(EEG, Scoring, EpochLength, Artefacts, ActualArtefacts, ...
            Channels, EdgeChannels, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, ...
            MaxChannelsToInterpolate, MinTimeSleepCycles, KeepTime, ICACachePath, Refresh);

        EEG = eeg_checkset(EEG);
        Chanlocs = EEG.chanlocs;

        save(DestinationPath, 'EEG', 'EpochLength', 'Scoring', 'ScoringIndexes', ...
            'ScoringLabels', 'Time', 'Artefacts', 'ActualArtefacts', ...
            'InterpolatedArtefacts', 'AllArtefacts', 'ArtefactLabels', ...
            'EpochsNoICA', 'KeepTime', 'Chanlocs', '-v7.3')

        close all
    end
end
