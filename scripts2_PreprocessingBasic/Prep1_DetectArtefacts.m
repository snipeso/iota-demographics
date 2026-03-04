% this script detects all the artefacts in the EEG in the time domain.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

 Lab = 'NIN';
% Lab = 'KISPI';
% Lab = 'SMART';
% Lab = 'Providence'; % TODO with electrode scramble
Refresh = false;
Parameters = artiParameters(Lab);
Paths = Parameters.Paths;

Datasets = Parameters.Datasets;

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinStageData;
MinEpochs = MinTime*60/EpochLength;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};

    LineNoise = Parameters.LineNoise.(Dataset);
    Source = fullfile(Paths.UncleanEEG, Dataset);
    Destination = check_folder(fullfile(Paths.Artefacts, Dataset));

    Files = oscip.list_filenames(Source);

    for FileIdx = 1:numel(Files)

        %%% load in EEG
        File = Files{FileIdx};

        if exist(fullfile(Destination, File), 'file') && ~Refresh
            disp(['Already did ', File])
            continue
        end

        load(fullfile(Source, File), 'EEG', 'Scoring', 'Time')

        EEG = select_eeg_channels(EEG, Channels.EEG, false); % remove first non EEG channels, since these should NOT be involved in interpolation. Also, no cz channel for interp
        Chanlocs = EEG.chanlocs;

        %%
        if numel(Time)~=numel(Scoring)
            Time = linspace(0, numel(Scoring)*EpochLength/60/60, numel(Scoring));
        end
        TotEpochs = numel(Time);
        
        [AllArtefacts, Artefacts, ArtefactLabels] = automatically_detect_artefacts(EEG, LineNoise, EpochLength, TotEpochs);

        save(fullfile(Destination, File), 'EpochLength', 'Scoring', 'ScoringIndexes', 'ScoringLabels', 'Time', ...
            'Artefacts', 'AllArtefacts', 'ArtefactLabels', 'Chanlocs', '-v7.3')
        close all

        try
        sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, Destination, ['Artefacts', File]);

        figure('Units','centimeters', 'Position',[0 0 6 6])
        nArtefacts = sum(Artefacts, 2)./size(Artefacts, 2);
        chART.plot.eeglab_topoplot(nArtefacts, Chanlocs)
        colorbar
        chART.save_figure(['Topo_', replace(File, '.mat', '.png')], Destination)
        catch
            warning('problem plotting')
        end
        end
end