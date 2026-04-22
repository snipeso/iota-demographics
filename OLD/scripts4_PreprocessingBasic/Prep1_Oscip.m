clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Lab = 'NIN';
Refresh = false;
Parameters = artiParameters(Lab);
Paths = Parameters.Paths;

Datasets = Parameters.Datasets;
Datasets = {'SleepLearning'};

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
LineNoise = Parameters.LineNoise;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinChannelData;
MinEpochs = MinTime*60/EpochLength;
MinGapTime = Parameters.MinGap;
MinGapEpochs = MinGapTime*60/EpochLength;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};

    SourceArtefacts = fullfile(Paths.Artefacts, Dataset);
    SourceEEG = fullfile(Paths.UncleanEEG, Dataset);
    Destination = check_folder(fullfile(Paths.Processed, Dataset));

    Files = oscip.list_filenames(SourceArtefacts, '.mat');

    for FileIdx = 1:numel(Files)

        %%% load in EEG
        File = Files{FileIdx};

        if exist(fullfile(Destination, File), 'file') && ~Refresh
            disp(['Already did ', File])
            continue
        end

        try
            load(fullfile(SourceArtefacts, File), 'Artefacts', 'Chanlocs')
            load(fullfile(SourceEEG, File), 'EEG', 'Scoring', 'Time')

            Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, ...
                MaxChannelsToInterpolate, MinEpochs, MinGapEpochs); % this is what differentiates artefacts from actual artefacts

            [EEG, Artefacts] =light_eeg_preprocessing(EEG, Artefacts, Channels.EEG, EpochLength);
            Chanlocs = EEG.chanlocs;

            [EpochPower, Frequencies, SmoothPower, PeriodicPower, FrequenciesPeriodic, ...
                Exponents, Offsets, PeriodicPeaks,  Errors, RSquared, Scoring, Time, Artefacts]  = ...
                calculate_spectral_power(EEG, EpochLength, Scoring, Time, Artefacts, Parameters);

            save(fullfile(Destination, File), 'EpochLength', 'EpochPower', 'Frequencies', 'SmoothPower',...
                'Exponents', 'Offsets', 'FrequenciesPeriodic', 'PeriodicPeaks', 'PeriodicPower', ...
                'Errors', 'RSquared', 'Chanlocs', 'Scoring', 'ScoringIndexes', 'ScoringLabels', 'Time', ...
                'Artefacts')
            close all
            if isempty(Scoring)
                continue
            end

            diagnostic_plots(PeriodicPower, FrequenciesPeriodic, Time, EpochLength, ...
                Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, ...
                File, Destination)
        catch
            warning('something went wrong')
            continue
        end
    end
end
