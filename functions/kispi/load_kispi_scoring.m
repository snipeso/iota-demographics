function [isComplete, Time, Scoring, Artefacts, Chanlocs] = load_kispi_scoring(FilePath)
% isComplete is true/false if all the correct factors were in the file
% Power is a Channel x Frequency x Epoch matrix
% Freqs are frequencies from 0 to 40 Hz in 0.25 Hz steps
% Time is a vector in hours for each epoch. The numbers after the decimal
% are fraction of the hour, not minutes
% Scoring is a vector with 1: REM, 0:Wake, -1: NREM1, -2: NREM2, -3, NREM3,
% and nan if something else was provided.
% Artefacts is a 0/1 matrix with 0 if there was an artfact, and nan if
% nothing was provided (for REM and wake)
% Part of iota, Snipes, 2024.

isComplete = false;
Time = [];
Scoring = [];
Artefacts = [];
StandardChanlocs = load('StandardChanlocs128.mat', 'StandardChanlocs');
Chanlocs = StandardChanlocs;

%%% load in data
if~exist(FilePath, 'file')
    warning(['No sleep file for ', FilePath])
    return
end

if contains(FilePath, '.mat')
    load(FilePath, 'artndxn', 'vissymb')
    if ~exist('vissymb', 'var')
        load(FilePath, 'visnum')
        if ~exist('visnum', 'var')
            warning('no scoring whatsoever')
            return
        end
    end
elseif contains(FilePath, '.vis')
    [~, vissymb, ~] = visfun.readtrac(FilePath, 1);
else
    warning('something went wrong')
end

if ~exist('artndxn', 'var')
    warning(['missing artifact rejection for ', FilePath])
    if exist('vissymb', 'var')
        artndxn = nan(128, numel(vissymb));
    elseif exist('visnum', 'var')
        artndxn = nan(128, numel(visnum));
    else
        warning('nothing to go on')
        return
    end
end


%%% reorder spectrogram so that it is Channel x Frequency x Epoch
Dimentions = size(artndxn);

ChannelDim = find(Dimentions==128);
if isempty(ChannelDim)
    warning(['incorrect channels for', FilePath])
    return
end

TimeDim = setdiff(1:2, ChannelDim);

%%% Convert scoring to numbers
Scoring = nan(1, Dimentions(TimeDim));


if exist('visnum', 'var')
    load(FilePath, 'visnum')

    Scoring(visnum==1) = 0; % wake; I switch wake and REM compared to how the data was originally saved
    Scoring(visnum==-1) = -1; % NREM1
    Scoring(visnum==-2) = -2; % NREM2
    Scoring(visnum==-3) = -3; % NREM3
    Scoring(visnum==0) = 1; % REM

    if ~exist('visnum', 'var')
        warning(['missing scoring for ', FilePath])
        return
    end

else

    Scoring(vissymb=='0') = 0; % wake
    Scoring(vissymb=='1') = -1; % NREM1
    Scoring(vissymb=='2') = -2; % NREM2
    Scoring(vissymb=='3') = -3; % NREM3
    Scoring(vissymb=='r') = 1; % REM
end



%%% Frequencies & time
Time = linspace(0, (Dimentions(TimeDim)*20)/60/60, Dimentions(TimeDim));


%%% artefacts
if size(artndxn, 1) == Dimentions(ChannelDim)
    Artefacts = artndxn;
else
    Artefacts = artndxn';
end

% original scoring cosnidered wake and rem automatically an artefact.
Artefacts = double(Artefacts);
Artefacts(:, Scoring==1 | Scoring==0) = nan;

isComplete = true;