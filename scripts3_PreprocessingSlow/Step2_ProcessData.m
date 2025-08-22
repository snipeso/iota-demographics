% This script takes the highly cleaned REM and NREM data, and chops it into
% epochs to work with Elena's preprocessing scripts.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Lab = 'KISPI';
% Lab = 'NIN';
Refresh = false;

Parameters = icaPrepParameters(Lab);
Paths = Parameters.Paths;

WelchWindowLength = Parameters.Welch.WindowLength;
WelchOverlap = Parameters.Welch.Overlap;

FrequencyRange = Parameters.FOOOF.FrequencyRange; % frequencies over which to fit the model
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

% plot parameters
ScatterPlotDotSize = 5; % dots are sized based on periodic peak amplitude, but this scales the whole range
ScatterPlotDotTransparency = .2;
xLog = false;
yLog = false;

SourceEEG = Paths.ICAProcessed;
DestinationEEG = Paths.Final;

WindowLength = 4; % seconds; should be multiple of epochlength, otherwise epoch edges will no longer be ignored

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

Files = oscip.list_filenames(SourceEEG);
nParticipants = numel(Files);

for FileIdx = 1:nParticipants


    Filename = Files{FileIdx};
    DestinationPath = fullfile(DestinationEEG, Metadata.Dataset{FileIdx}, Filename);

    if ~Refresh && exist(DestinationPath, 'file')
        disp(['Already did ', Filename])
        continue
    end

    % load in EEG
    load(fullfile(SourceEEG, Filename), 'NREMEEG', 'REMEEG')

    NREMEEG = epoch_data(NREMEEG, WindowLength);

        Data = eeglab2fieldtrip(EEG, 'raw', 'none');
    save(fullfile(Destination, NewFilename), 'Data', '-v7.3');
   

end



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function EEG = epoch_data(EEG, WindowLength)

Window =  2^nextpow2(WindowLength*EEG.srate);

% create event markers in the EEG
Starts = 1:Window:Points;
Indx = numel(EEG.event)+1;
for Indx_S = 1:numel(Starts)

    EEG.event(Indx).latency = Starts(Indx_S);
    EEG.event(Indx).duration = .5;
    EEG.event(Indx).channel = 0;
    EEG.event(Indx).type = 'Epoch_Start';
    EEG.event(Indx).code = 'edge';
    Indx = Indx+1;
end

  % remove all events that are marked as boundaries
        EEG.event(strcmp({EEG.event.type}, 'boundary')) = [];
   % epoch data into the windows
        EEG = pop_epoch(EEG, {'Epoch_Start'}, [0 Window/fs]);
end
