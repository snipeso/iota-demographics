clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = smartPrepParameters();
Paths = Parameters.Paths;
srateDwn = Parameters.NewSampleRate;
LowPassFilter = Parameters.LowPassFilter;
Refresh = false;
Sessions = Parameters.Sessions;
Dataset = 'SMART';

Destination = check_folder(fullfile(Paths.Preprocessed, 'Specparam', 'MAT', Dataset));
Source = fullfile(Paths.RawEEG);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

% load inskipped sample table
CSV = readtable(fullfile(Paths.Metadata, 'MissingSamples.csv'));

Participants = oscip.list_filenames(Source, '');

load('StandardChanlocs128.mat', 'StandardChanlocs')
for ParticipantIdx = 1:numel(Participants)
    for SessionIdx = 1:2
        A = tic;

        %%% load in data

        Participant = Participants{ParticipantIdx};
        Session = Sessions{SessionIdx};

        NewFilename = [Participant, '_', Dataset, '_', Session, '.mat'];

        if ~Refresh && exist(fullfile(Destination,  NewFilename), 'file')
            disp(['Already did ', NewFilename])
            continue
        end

        % load in EEG data
        SourceFolder = fullfile(Source, Participant, Session);
        EEGFiles = oscip.list_filenames(SourceFolder, '.vhdr');

        if numel(EEGFiles)>1
            AllEEG = [];

            Row = ismember(CSV.Participant, Participant) & ismember(CSV.Session, Session);

            for FileIdx= 1:numel(EEGFiles)
                EEG = pop_loadbv(SourceFolder, EEGFiles{FileIdx});

                % add blanks for time gaps
                if any(Row) && FileIdx < numel(EEGFiles)
                    nExtraPoints = CSV.(['Gap', num2str(FileIdx)])(Row);
                    if isempty(nExtraPoints)
                        error('missing gap information')
                    end
                    nOriginal = size(EEG.data, 2);
                    EEG.data(:, nOriginal+1:nOriginal+nExtraPoints) = 0;
                end

                EEG = eeg_checkset(EEG);
                AllEEG = eeg_store(AllEEG, EEG, FileIdx);
            end
            EEG = pop_mergeset(AllEEG, 1:numel(EEGFiles), 0);

        elseif numel(EEGFiles)==1
            EEG = pop_loadbv(SourceFolder, EEGFiles{1});
        else
            warning(['Could not find ' NewFilename])
            continue
        end

        EEG = eeg_checkset(EEG);
        EEG = pop_select(EEG, 'channel', 1:128);
        EEG.chanlocs = StandardChanlocs;

        % load in scoring data
        ScoringFile = oscip.list_filenames(SourceFolder, '.mat');
        if numel(ScoringFile) ~=1
            warning(['Problem with scoring file in ' NewFilename])
            continue
        end

        load(fullfile(SourceFolder, ScoringFile), 'n_output_mat')

        % prepare all the extra information in KISPI format
        [Time, Scoring, Artefacts] = convert_smart_scoring(n_output_mat, numel(StandardChanlocs));

        % filter and downsample so its same as kispi data
        EEG = pop_resample(EEG, srateDwn);
        Chanlocs = EEG.chanlocs;

        EEG.data = single(EEG.data);

        save(fullfile(Destination, NewFilename), ...
            'EEG', 'Chanlocs', 'Scoring', 'Time', 'Artefacts', '-v7.3') % ARTF: 0 is art, 1 is clean, nan is rem/wake
        disp(['Finished ',NewFilename, ' in ', num2str(toc(A)/60), ' min'])
    end
end