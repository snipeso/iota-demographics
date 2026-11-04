% this script loads in the raw EEG data from Paths.UncleanEEG and the
% already detected artefacts from Paths.Artefacts, removes artefacts and
% then runs ICA to clean the EEG, saving the cleaned EEG

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% parameters 
 
Lab = 'NIN';
Lab = 'KISPI';
Refresh = false;

Parameters = icaPrepParameters(Lab);
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;

Channels = Parameters.Channels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

ICAMinutes = [2 15];
ICAArtefactTypes = {'Eye', 'Heart', 'Muscle'};
MaxBadMuscleChannels = 10;

MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTimeSleepCycles = Parameters.MinTimeSleepCycles;
EdgeChannels = unique([Channels.outerEdge, Channels.innerEdge]);

MinTime = Parameters.MinChannelData;
MinGapTime = Parameters.MinGap;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};
    SourceEEG = fullfile(Paths.UncleanEEG, Dataset);
    SourceArtefacts = fullfile(Paths.Artefacts, Dataset);
    Destination = check_folder(fullfile(Paths.ICAPreprocessed, Dataset));
    LineNoise = Parameters.LineNoise.(Dataset);
    EpochLength = Parameters.EpochLengths.(Dataset);

    MinEpochs = MinTime*60/EpochLength;
    MinGapEpochs = MinGapTime*60/EpochLength;


    Files = oscip.list_filenames(SourceEEG);

    for FileIdx = 1:numel(Files)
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
        EEG = eeg_checkset(EEG);
        EEG.filename = '';
        EEG.filepath = ''; % not sure why this is suddenly a problem but oh well

        if  size(EEG.data, 2)/EEG.srate/EpochLength < numel(Scoring)-2*EpochLength
            warning(['Scoring and EEG dont match for ', File])
            continue
        end

        load(fullfile(SourceArtefacts, File), 'Artefacts', 'ArtefactLabels', 'Chanlocs')

        Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, ...
            MaxChannelsToInterpolate, MinEpochs, MinGapEpochs); % this is what differentiates artefacts from actual artefacts


        EEG = select_eeg_channels(EEG, Channels.EEG, false);

        if numel(Time) ~= numel(Scoring)
            Time = linspace(0, numel(Scoring)*EpochLength/60/60, numel(Scoring));
        end

        EEG = sprep.eeg.line_filter(EEG, LineNoise, false);
 
        EEG = sprep.eeg.add_cz(EEG);
        EEG = sprep.eeg.reref(EEG, []);
        EEG = pop_select(EEG, 'nochannel', size(EEG.data, 1)); % remove and then add CZ for rereferencing


        [EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate);

        Artefacts = remove_interpolated_from_artefacts(InterpolatedArtefacts, Artefacts, EEG.chanlocs, EdgeChannels);

        [EEG, Artefacts, InterpolatedArtefacts] = average_reference( ...
            EEG, Artefacts, InterpolatedArtefacts, Channels);

        [EEG, EpochsNoICA] = sprep.eeg.clean_whole_night_ica(EEG, Scoring, EpochLength, ...
            Artefacts, ICAMinutes, ICAArtefactTypes, MaxBadMuscleChannels, MinTimeSleepCycles);

        EEG.data = single(EEG.data);
 
        EEG = eeg_checkset(EEG);

        save(DestinationPath, 'EEG', 'EpochLength', 'Scoring', 'ScoringIndexes', ...
            'ScoringLabels', 'Time', 'Artefacts', ... 
            'InterpolatedArtefacts', 'ArtefactLabels', ...
            'EpochsNoICA', '-v7.3')

        close all
    end
end
