% For a hand-selected list of filenames, runs cycle-by-cycle burst
% detection on the longest clean REM bout, across overlapping narrow iota
% bands (Iota1-Iota5). One file per recording is saved to
% Cache/BurstDetection/ with the same filename as the source EEG.
% Inputs:  Specparam mat (Scoring, Artefacts), EEG mat
% Outputs: <Cache>/BurstDetection/<Filename> (Bursts, EEGSnippet, NarrowbandRanges)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
Channels = Parameters.Channels;

SourcePower = Paths.SourcePower;
SourceEEG = Paths.SourceEEG;
BurstDir = check_folder(fullfile(Paths.Cache, 'BurstDetection'));

% recordings to process; filenames in the form '<Participant>_<Dataset>_<Session>.mat'
% (the Dataset folder is parsed from the middle field)
% Filenames = {'P003_ADHD_Session1.mat' 'ercp1214_ercp_Session1.mat'};
Filenames = {'P188_EPISL_Session2.mat' 'ercp1214_ercp_Session1.mat'};

% overlapping narrow iota bands
NarrowbandRanges = struct();
NarrowbandRanges.Iota1 = [22 28];
NarrowbandRanges.Iota2 = [25 31];
NarrowbandRanges.Iota3 = [28 34];
NarrowbandRanges.Iota4 = [31 37];
NarrowbandRanges.Iota5 = [34 40];

% burst detection criteria (same as iota-neurophys LSMParameters)
CriteriaSet = struct();
CriteriaSet.MonotonicityInAmplitude = 0.9;
CriteriaSet.AmplitudeConsistency = .3;
CriteriaSet.isTruePeak = 1;
CriteriaSet.isProminent = 1;
CriteriaSet.MinCyclesPerBurst = 4;
CriteriaSet.ShapeConsistency = .4;
CriteriaSet.FlankConsistency = .4;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

% top-10 channels per recording for iota in REM (from Analysis2)
load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata', 'Top10ChannelsREMBands')
IotaBandIdx = find(strcmp(fieldnames(Parameters.Bands), 'Iota'));

for FileIdx = 1:numel(Filenames)

    Filename = Filenames{FileIdx};
    Parts = split(extractBefore(Filename, '.mat'), '_');
    Participant = Parts{1};
    Dataset = Parts{2};
    Session = str2double(extractAfter(Parts{3}, 'Session'));
    EpochLength = Parameters.EpochLengths.(Dataset);

    %%% load data
    load(fullfile(SourcePower, Dataset, Filename), 'Scoring', 'Artefacts')
    load(fullfile(SourceEEG, Dataset, Filename), 'EEG')

    %%% top channels for iota REM
    RecordingIdx = find(strcmp(Metadata.Participant, Participant) & ...
        strcmp(Metadata.Dataset, Dataset) & Metadata.Session == Session);
    TopChannels = squeeze(Top10ChannelsREMBands(RecordingIdx, IotaBandIdx, :));
    TopChannels = TopChannels(~isnan(TopChannels));

    %%% mask artefactual epochs (those bad on every channel) so the REM bout breaks at them
    Scoring(all(Artefacts, 1)) = nan;

    %%% pick longest contiguous REM bout
    [Starts, Ends] = sprep.utils.data2windows(Scoring==1);
    [~, BoutIdx] = max(Ends - Starts);
    REMWindow = [Starts(BoutIdx)-1, Ends(BoutIdx)]*EpochLength; % epoch boundaries to seconds

    EEG = pop_select(EEG, 'channel', Channels.EEG);
    EEG = add_cz(EEG);
    EEG = sprep.eeg.zero_artefacts(EEG, Artefacts, 0, EpochLength);
        EEG = pop_reref(EEG, []);

    EEGSnippet = pop_select(EEG, 'time', REMWindow, ...
        'channel', labels2indexes(TopChannels, EEG.chanlocs));

    %%% filter to remove low frequency activity
    EEGSnippet = eeg_checkset(EEGSnippet);
    EEGSnippet = pop_eegfiltnew(EEGSnippet, 10);
    EEGSnippet = pop_eegfiltnew(EEGSnippet, [], 45);



    %%% detect bursts across all narrow iota bands
    Bursts = burst_detection(EEGSnippet, NarrowbandRanges, CriteriaSet);
    Bursts([Bursts.BurstFrequency] <= 25 | [Bursts.BurstFrequency] > 40) = []; % remove non-iota
    
    Bursts = cycy.average_cycles(Bursts, {'Amplitude', 'BurstFrequency'});
    BurstClusters = cycy.aggregate_bursts_into_clusters(Bursts, EEGSnippet, 3);

    Bursts = Bursts(sort([BurstClusters.ClusterBurstsIdx]));

    save(fullfile(BurstDir, Filename), 'Bursts', 'EEGSnippet', 'NarrowbandRanges', 'CriteriaSet', 'BurstClusters')
    disp(['Finished ', Filename])
end
