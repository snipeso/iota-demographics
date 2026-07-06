clear
clc
close all

Refresh = false;
Parameters = twinParameters();
Paths = Parameters.Paths;

Destination = Paths.Assembled;

PowerFiles = oscip.list_filenames(Paths.Power, '.mat');
ScoringFiles = oscip.list_filenames(Paths.Scoring, '.mat');
% PowerFilesAdjusted = replace(PowerFiles, 'time1_', 'time');

ParametersFOOOF = Parameters.FOOOF;
MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinChannelData;
EpochLength = Parameters.EpochLength;
MinEpochs = MinTime*60/EpochLength;

MinGapTime = Parameters.MinGap;
MinGapEpochs = MinGapTime*60/EpochLength;

ScoringIndexes = Parameters.ScoringIndexes;
ScoringLabels = Parameters.ScoringLabels;

load(fullfile(Paths.Metadata, 'chanLocs.mat'), 'eloc')
Chanlocs = eeg_checkchanlocs(eloc);

for FileIdx = 1:numel(PowerFiles)

    % load in info from different files
    PowerFile = PowerFiles{FileIdx};
    token = regexp(PowerFile, '^(.*)_\d+_avREF\.mat$', 'tokens');
    pID = token{1};
    pID = pID{1};
    ScoringFile = ScoringFiles(contains(ScoringFiles, pID));

    if isempty(ScoringFile)
        warning(['couldnt find scoring for ', pID])
        continue
    elseif numel(ScoringFile)>1
        warning(['Too many scoring files for ', pID])
        continue
    end

    if ~Refresh && exist(fullfile(Destination, [pID, '.mat']), 'file')
        disp(['Already did ' pID])
        continue
    end

    load(fullfile(Paths.Scoring, ScoringFile), 'stageData')
    load(fullfile(Paths.Power, PowerFile), 'f', 'spec')

    % rename parameters
    EpochLength = stageData.win;
    SampleRate = stageData.srate;
    Frequencies = f';

    % reformat scoring
    OldScoring = stageData.stages;
    Scoring = nan(1, numel(OldScoring));
    Time = stageData.stageTime/60; % in hours not minutes
    Scoring(OldScoring==0) = 0; % wake
    Scoring(OldScoring==1) = -1; % n1
    Scoring(OldScoring==2) = -2; % N2
    Scoring(OldScoring==3) = -3; % N3
    Scoring(OldScoring==4) = -3; % N3
    Scoring(OldScoring==5) = 1; % REM

    % change order of power to Ch x epoch x freq
    EpochPower = permute(spec, [3 2 1]);

    if size(EpochPower, 2) ~=numel(Scoring)
        warning(['Mismatch in scoring and power for ', pID])
        continue
    end

    save(fullfile(Destination, [pID, '.mat']), 'EpochPower', 'Scoring', 'Time', 'Frequencies', 'Chanlocs')
    disp(['Finished ', pID])

end