% For a hand-selected subset of recordings, runs cycle-by-cycle burst
% detection on the longest clean REM bout, across overlapping narrow iota
% bands (Iota1-Iota5). One file per recording is saved to
% Cache/BurstDetection/ with the same filename as the source EEG.
% Inputs:  AllStagePeaksByBand.mat (Metadata), Specparam mat (Scoring, Artefacts), EEG mat
% Outputs: <Cache>/BurstDetection/<originalFilename>.mat (Bursts, EEGSnippet, NarrowbandRanges)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;

SourcePower = Paths.SourcePower;
SourceEEG = Paths.SourceEEG;
CacheDir = Paths.Cache;
BurstDir = check_folder(fullfile(CacheDir, 'BurstDetection'));

% recordings to process (indexes into Metadata from AllStagePeaksByBand)
RecordingIndexes = [];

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

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

for RecordingIdx = RecordingIndexes

    %%% load data
    [SpecparamPath, Dataset] = filepath_from_metadata(SourcePower, Metadata, RecordingIdx);
    load(SpecparamPath, 'Scoring', 'Artefacts')

    EEGPath = filepath_from_metadata(SourceEEG, Metadata, RecordingIdx);
    load(EEGPath, 'EEG')

    EpochLength = Parameters.EpochLengths.(Dataset);

    %%% mask artefactual epochs (those bad on every channel) so the REM bout breaks at them
    Scoring(all(Artefacts, 1)) = nan;

    %%% pick longest contiguous REM bout
    [Starts, Ends] = sprep.utils.data2windows(Scoring==1);
    [~, BoutIdx] = max(Ends - Starts);
    REMWindow = [Starts(BoutIdx)-1, Ends(BoutIdx)]*EpochLength; % epoch boundaries to seconds

    EEGSnippet = pop_select(EEG, 'time', REMWindow);

    %%% filter to remove drifts and high-frequency content (same as iota-neurophys Analysis3)
    EEGSnippet = eeg_checkset(EEGSnippet);
    EEGSnippet = pop_eegfiltnew(EEGSnippet, .5);
    EEGSnippet = pop_eegfiltnew(EEGSnippet, [], 45);

    %%% detect bursts across all narrow iota bands
    Bursts = burst_detection(EEGSnippet, NarrowbandRanges, CriteriaSet);
    Bursts = cycy.average_cycles(Bursts, {'Amplitude', 'Frequency'});

    %%% save with same filename as source EEG
    [~, Filename] = fileparts(EEGPath);
    save(fullfile(BurstDir, [Filename, '.mat']), 'Bursts', 'EEGSnippet', 'NarrowbandRanges', 'CriteriaSet')
    disp(['Finished ', Filename])
end
