% this code moves the NIN data into the same file and folder structure as
% the KISPI data. It takes foreeeever
% Need to run these first, and need to have sleeptrip and bids
% addpath('C:\Users\colas\Code\External\bids-matlab\')
% addpath('C:\Users\colas\Code\External\sleeptrip\')
% st_defaults

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = ninPrepParameters();
Paths = Parameters.Paths;
srateDwn = Parameters.NewSampleRate;
LowPassFilter = Parameters.LowPassFilter;
Refresh = false;

Destination = fullfile(Paths.Preprocessed, 'Specparam', 'MAT');


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run


% load in metadata table
CSV = readtable(fullfile(Paths.Metadata, 'selectedRecords.csv'));

for RowIdx = 1:size(CSV, 1)
    A = tic;
     try
        %%% load in data
        Path = CSV.path{RowIdx};
        Path = replace(Path, 'T:\data\nin', Paths.RawEEG);
        RunID = ['run-0', num2str(CSV.run(RowIdx))];

        switch CSV.run(RowIdx)
            case 1
                Session = 'Session1';
            case 2
                Session = 'Session2';
            otherwise
                warning('unknown run')
                continue
        end

        ParticipantID = CSV.sub{RowIdx};
        Dataset = ParticipantID(1:4);
        NewFilename = [ParticipantID, '_', Dataset, '_', Session, '.mat'];

        Destination_Dataset = check_folder(fullfile(Destination, Dataset));

        if ~Refresh && exist(fullfile(Destination_Dataset, NewFilename), 'file')
            disp(['Already did ', NewFilename])
            continue
        end

        ninPaths = nin_night_files(Path, RunID);
        [data, elec, scoring_orig] = nin_BIDS_import(ninPaths);

        %%% standardize EEG data to KISPI

        Chanlocs = elec2chanlocs(elec);

        % prepare all the extra information in KISPI format
        [Time, Scoring, Artefacts, Arousals] = convert_nin_scoring(scoring_orig, numel(Chanlocs));

        % convert EEG
        EEG = format_eeglab(data, Chanlocs);
        clear data % reduce stuff in memory


        % split data into main net and external channels
        Periphery = pop_select(EEG, 'channel', find(contains({EEG.chanlocs.labels}, 'P')));
        EEG = pop_select(EEG, 'channel', find(~contains({EEG.chanlocs.labels}, 'P')));

        % reduce to 128 channels
        EEG = downchannel_256_to_128(EEG, true);

        % filter and downsample so its same as kispi data
        EEG = pop_eegfiltnew(EEG, [], LowPassFilter);
        EEG = pop_resample(EEG, srateDwn);
        Chanlocs = EEG.chanlocs;

        EEG.data = single(EEG.data);

        save(fullfile(Destination_Dataset, NewFilename), ...
            'EEG', 'Chanlocs', 'Scoring', 'Time', 'Artefacts', 'Arousals', 'scoring_orig', 'Periphery', '-v7.3') % ARTF: 0 is art, 1 is clean, nan is rem/wake
        disp(['Finished ',NewFilename, ' in ', num2str(toc(A)/60), ' min'])
    catch
         disp('Couldnt run a file')
     end
end

