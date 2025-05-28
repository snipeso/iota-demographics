% This script applies oscip to EEG data, calculating power for each epoch,
% as well as decomposing that into aperiodic and periodic components. It
% doesn't do any preprocessing, does not rely on any manually cleaned data;
% it's to test what results can emerge without doing anything to the data
% (make sure to reference that Delorme/Makeig paper a proposito)

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Lab = 'KISPI';
Refresh = true;

Parameters = quickPrepParameters(Lab);
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;
EpochLength = Parameters.EpochLength;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

WelchWindowLength = Parameters.Welch.WindowLength;
WelchOverlap = Parameters.Welch.Overlap;

FrequencyRange = Parameters.FOOOF.FrequencyRange; % frequencies over which to fit the model
SmoothSpan = Parameters.FOOOF.SmoothSpan;
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.peak_width_limits;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

Destination = Paths.Oscip;
Source = Paths.UncleanEEG;

%%%%%%%%%%%%%%%%%%%%%%%
%%% load in data

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};

    DatasetDestination = fullfile(Destination, Dataset);
    check_folder(DatasetDestination)

    DatasetSource = fullfile(Source, Dataset);
    Files = list_filenames(DatasetSource);

    for FileIdx = 1:numel(Files)

        File = Files{FileIdx};

        if exist(fullfile(DatasetDestination, File), 'file') & ~Refresh
            disp(['Already did ', File])
            continue
        end

        %%% load in data
        load(fullfile(Paths.RawData, Filename_EEG), 'EEG')

        EEG = pop_select(EEG, 'nochannel', EEG.idnoteeg);

        % TODO:
        % Remove bad channel
        EEGF = pop_eegfiltnew(EEG, [], 40);
        Diff = diff(EEGF.data');
        Diff(Diff==0) = nan;
        RatioBadDiffs = sum(abs(Diff)>100)./sum(abs(Diff)<50);
        BadChannels = RatioBadDiffs > 2;
        EEG = pop_select(EEG, 'nochannel', find(BadChannels));
        % EEG.data(abs(EEG.data)>1000) = 0;
        EEG = pop_reref(EEG, []);


        % EEG = pop_interp(EEG, StandardChanlocs);


        Data = double(EEG.data);
        SampleRate = EEG.srate;
        Chanlocs = EEG.chanlocs;


        % calculate power
        [EpochPower, Frequencies] = oscip.compute_power_on_epochs(Data, ...
            SampleRate, EpochLength, WelchWindowLength, WelchOverlap);

        SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, SmoothSpan);
        SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, SmoothSpan); % better for fooof if the spectra are smooth


        % run FOOOF
        [Slopes, Intercepts, FooofFrequencies, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
            = oscip.fit_fooof_multidimentional(SmoothPower, Frequencies, FrequencyRange, MaxError, MinRSquared, AdditionalParameters);


        Scoring = oscip.utils.fix_off_by_one_scoring(Scoring, size(Slopes, 2), 2);

        save(fullfile(Destination, [ParticipantID, '_oscip.mat']), 'EpochLength', 'EpochPower', 'Frequencies', 'SmoothPower',...
            'Slopes', 'Intercepts', 'FooofFrequencies', 'PeriodicPeaks', 'PeriodicPower', 'Errors', 'RSquared', 'Chanlocs', 'Scoring', 'ScoringIndexes', 'ScoringLabels')


        ScatterPlotDotSize = 5; % dots are sized based on periodic peak amplitude, but this scales the whole range
        ScatterPlotDotTransparency = .2;
        xLog = false;

        yLog = false;


        PeriodicPower = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors);

        close all

        oscip.plot.temporal_overview(squeeze(mean(PeriodicPower,1, 'omitnan')), ...
            FooofFrequencies, EpochLength, Scoring, ScoringIndexes, ScoringLabels, Slopes, [], [])
        save_fig(Destination, [Filename_EEG, '_timecourse'])

        oscip.plot.frequency_overview(PeriodicPower, FooofFrequencies, PeriodicPeaks, ...
            Scoring, ScoringIndexes, ScoringLabels, ScatterPlotDotSize, ScatterPlotDotTransparency, xLog, yLog)
        save_fig(Destination, [Filename_EEG, '_Frequencies'])

    end
end