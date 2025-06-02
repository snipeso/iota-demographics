function [data, elec, scoring] = prepare_data_181_mastoids(thisRecord)

% This function performs standard preprocessing on raw high-density EEG data. Specifically:
% - load all relevant data (electrodes, channels, scoring, manual markers, EEG)
% - exclude non-scalp channels
% - re-reference to digitally linked mastoids (dropping mastoids chanels themselves)
% - construct "elec" structure matching channels in data
% - high-pass (0.3 Hz) and notch filter (50 Hz)
% Final output:
% - data (181 channels)
% - elec (matching "data")
% - scoring (sleep scores matching "data", including recording start [from scans file] and sleep opportunity on/off information from manual markers)

%-------specify files-----

%%
%----get electrode information
%electrode names/locations: bids-compliant tsv
fileElectrodes=thisRecord.file_electrodes_tsv{1}; %note: full paths hardcoded for particular machine

% read electrodesTable
electrodesTable=struct2table(bids.util.tsvread(fileElectrodes));

%convert to FieldTrip-like elec structure
elec=struct('chanpos',electrodesTable{:,{'x','y','z'}},'label',{electrodesTable{:,'name'}});

%%
%---get channel information
fileChannels=thisRecord.file_channels_tsv{1};

channelsTable=struct2table(bids.util.tsvread(fileChannels));

%%

%scans file (containing acquisition time)
scansTable=table;

fileScans=thisRecord.file_SCANS{1};
if isfile(fileScans)
    scansTable=struct2table(bids.util.tsvread(fileScans));
end

%%
%-------get the manual markers
%manual markers of lights out/on: bids-compliant tsv
fileMarkersManual=thisRecord.file_manualmarkers_events_tsv{1};

%read the manual marker file (doesn't always exist)
markersTable=table;
if isfile(fileMarkersManual)
    markersTable=struct2table(bids.util.tsvread(fileMarkersManual));
end


%%
%----read in the scoring

%sleep scores and arousals: custom format provided by Sleep Cure Solutions
fileScoring=thisRecord.file_scsscoringarousals_events_xml{1};

cfg = [];
cfg.scoringfile      = fileScoring;
cfg.scoringformat    = 'sleep_cure_solutions_xml';
cfg.to = 'aasm';
scoring = st_read_scoring(cfg);

%initialize sleep opportunity markers
sleepopon=[];
sleepopoff=[];
recordingStartDatetime=NaT;

try
    sleepopon_ind=find(strcmp(markersTable.value,'lights_out'));
    sleepopon=markersTable{sleepopon_ind,'onset'};
end

try
    sleeopoff_ind=find(strcmp(markersTable.value,'lights_on'));
    sleepopoff=markersTable{sleeopoff_ind,'onset'};
end

try
    recordingStartDatetime=scansTable{contains(scansTable.filename,thisRecord.filename{1}),'acq_time'}{1};
end

%assign markers to scoring
scoring.sleepopon=sleepopon;
scoring.sleepopoff=sleepopoff;
scoring.startdatetime = recordingStartDatetime;
%%
%------read EEG----------

%eeg file: Brainvision vdhr/eeg/vmrk triplet. use vhdr file for reading
fileEEG=fullfile(thisRecord.path{1},thisRecord.filename{1}); %note: construct full path from path and filename

%read all EEG (Cz-referenced) + physiology
cfg=[];
cfg.dataset=fileEEG;
cfg.continuous = 'yes';
cfg.readbids='no'; %ensures FT doesn't try to read bids tables
data_full=ft_preprocessing(cfg); %may take a minute

data = data_full;

%%
%-----select channels---
% electrodeInds=strcmp(electrodesTable.region,'scalp');
% scalpElectrodeLabels=electrodesTable{electrodeInds,'name'};
% 
% cfg=[];
% cfg.channel=scalpElectrodeLabels;
% data=ft_preprocessing(cfg,data_full);
%%
% %--------rereference-----
% refLabels={'E94','E190'};%mastoids
% %removeLabels={'E133','E145','E165','E174'};%disconnected channels (usually)
% removeLabels={};
% cfg=[];
% cfg.data=data;
% cfg.reflabel=refLabels;
% cfg.removelabel=removeLabels;
% data=st_reref(cfg);
% 
% %%
% %match elec to available channels in data
% cfg=[];
% cfg.elec=elec;
% cfg.data=data;
% elec=st_match_elec_to_data(cfg);
% 
% %%
% %-----------filter----------
% cfg=[];
% cfg.hpfilter      =  'yes';
% cfg.hpfreq        = 0.3;
% cfg.bsfilter  = 'yes'; % band-stop method
% cfg.bsfreq    = [48 52];
% 
% data=ft_preprocessing(cfg,data);