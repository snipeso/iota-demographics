clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Lab = 'NIN';
% Lab = 'KISPI';
% Lab = 'SMART';
Refresh = false;
Parameters = artiParameters(Lab);
Paths = Parameters.Paths;

Datasets = Parameters.Datasets;

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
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

        % load(fullfile(SourceArtefacts, File), 'Artefacts', 'Chanlocs')

        % PATCH: (removing old artefact types; they are now gone from previous scripts, but this avoids rerunning everything)
        load(fullfile(SourceArtefacts, File), 'AllArtefacts', 'ArtefactLabels')


        load(fullfile(SourceEEG, File), 'EEG', 'Scoring', 'Time')

        KeepArtefacts = ismember(ArtefactLabels, {'Muscle', 'Big', 'Flat', 'Unplugged'});

        AllArtefacts = sprep.resample_artefacts(AllArtefacts(KeepArtefacts), EEG.srate, EpochLength, size(EEG.data, 2), numel(Time));
        Artefacts = sprep.merge_artefacts(AllArtefacts);

        [EEG, Artefacts, AllArtefacts] =light_eeg_preprocessing(EEG, Artefacts, Channels.EEG, EpochLength, AllArtefacts);
        Chanlocs = EEG.chanlocs;

        [EpochPower, Frequencies, SmoothPower, PeriodicPower, FrequenciesPeriodic, ...
            Exponents, Offsets, PeriodicPeaks,  Errors, RSquared, Scoring, Time, Artefacts]  = ...
            calculate_spectral_power(EEG, EpochLength, Scoring, Time, Artefacts, Parameters);


        %%% detect final artefacts based on sepectra

        [ActualArtefactsSpec, AllArtefactsSpec, ArtefactLabelsSpec] = specparam_artefact_detection( ...
            Exponents, Offsets,  Errors, RSquared, Parameters.FOOOF);

        Artefacts = Artefacts | ActualArtefactsSpec;
        AllArtefacts = cat(2, AllArtefacts, AllArtefactsSpec);
        AllArtefacts = oscip.utils.resize_all_artefacts(AllArtefacts);
        ArtefactLabels = cat(2, ArtefactLabels, ArtefactLabelsSpec);

        Artefacts = remove_bad_epochs_and_channels(Artefacts, Chanlocs, ...
            MaxChannelsToInterpolate, MinEpochs, MinGapEpochs); % this is what differentiates artefacts from actual artefacts

        save(fullfile(Destination, File), 'EpochLength', 'EpochPower', 'Frequencies', 'SmoothPower',...
            'Exponents', 'Offsets', 'FrequenciesPeriodic', 'PeriodicPeaks', 'PeriodicPower', ...
            'Errors', 'RSquared', 'Chanlocs', 'Scoring', 'ScoringIndexes', 'ScoringLabels', 'Time', ...
            'Artefacts')
        close all
        if isempty(Scoring)
            continue
        end

        try
            sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, Destination, ['ArtefactsAll', File]);


            diagnostic_plots(PeriodicPower, FrequenciesPeriodic,  EpochLength, ...
                Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, ...
                File, Destination)
        catch
            warning('problem plotting')
        end
        disp(['Finished ' File])
    end
end
