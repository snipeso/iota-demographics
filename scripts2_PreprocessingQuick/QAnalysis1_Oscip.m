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

Preprocessing = 'thresholds'; % options: 'nothing', 'thresholds', 'semiautomatic', 'automatic'

Lab = 'KISPI';
% Lab = 'NIN';
Refresh = false;

Parameters = quickPrepParameters(Lab);
Paths = Parameters.Paths;
Datasets = Parameters.Datasets;
Datasets = { 'BMS', 'BMSAdults', 'BMSSL', 'BMSSLmemo',  'Rebound'}; % To go faster

EpochLength = Parameters.EpochLength;
Channels = Parameters.Channels;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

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


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

switch Preprocessing
    case 'thresholds'
        Source = Paths.UncleanEEG;
    case 'semiautomatic'
    case 'automatic'
    otherwise
        error('Not correct Preprocessing type')
end

Destination = [Paths.Processed, '_', Preprocessing];

% Metadata = readtable(fullfile(Paths.Metadata, Parameters.Filenames.Metadata));

%%%%%%%%%%%%%%%%%%%%%%%
%%% load in data

for DatasetIdx = 1:numel(Datasets)
    Dataset = Datasets{DatasetIdx};

    DatasetDestination = fullfile(Destination, Dataset);
    check_folder(DatasetDestination)

    DatasetSource = fullfile(Source, Dataset);
    Files = list_filenames(DatasetSource, '.mat');

    for FileIdx = 1:numel(Files)


        %%% load in data

        File = Files{FileIdx};

        if exist(fullfile(DatasetDestination, File), 'file') & ~Refresh
            disp(['Already did ', File])
            continue
        end

        % only look at baseline nights (to start with)
        % FileParts = split(extractBefore(File, '.'), '_');
        % Condition = Metadata.Condition(strcmp(Metadata.Participant, FileParts{1}) & ...
        %     strcmp(replace(Metadata.Session, '_', ''), FileParts{3}));
        % if ~strcmp(Condition, 'base')
        %     continue
        % end

        A = tic;

        load(fullfile(DatasetSource, File), 'EEG', 'Scoring')


        %%% manipulate a little

        if ismember(Lab, {'KISPI', 'NIN'}) && numel(EEG.chanlocs)==128
            EEG = add_cz(EEG);  
        end

        % remove channels that are not EEG (not needed for average ref)
        EEG = pop_select(EEG, 'nochannel', Channels.NotEEG);

        % average reference
        EEG = pop_reref(EEG, []);

        Data = double(EEG.data);
        SampleRate = EEG.srate;
        Chanlocs = EEG.chanlocs;

        % calculate power
        [EpochPower, Frequencies] = oscip.compute_power_on_epochs(Data, ...
            SampleRate, EpochLength, WelchWindowLength, WelchOverlap);

        Scoring = oscip.utils.fix_off_by_one_scoring(Scoring, size(EpochPower, 2), 2);

        if all(isnan(Scoring))
            disp(['Skipping ', File])
            continue
        end

        % smooth signal so FOOOF works more smoothly
        SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan);
        SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth


        % run FOOOF
        [Slopes, Intercepts, FooofFrequencies, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
            = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, FrequencyRange, MaxError, MinRSquared, AdditionalParameters);

        AnalysisTime = toc(A);

        save(fullfile(DatasetDestination, File), 'EpochLength', 'EpochPower', 'Frequencies', 'SmoothPower',...
            'Slopes', 'Intercepts', 'FooofFrequencies', 'PeriodicPeaks', 'PeriodicPower', 'Errors', 'RSquared', 'Chanlocs', 'Scoring', 'ScoringIndexes', 'ScoringLabels', 'AnalysisTime')

        PeriodicPower = oscip.keep_only_clean_epochs(PeriodicPower, Slopes, Intercepts, RSquared, Errors);

        close all

        oscip.plot.temporal_overview(squeeze(mean(PeriodicPower,1, 'omitnan')), ...
            FooofFrequencies, EpochLength, Scoring, ScoringIndexes, ScoringLabels, Slopes, [], [])
        chART.save_figure(replace(['Timecourse_', File], '.mat', '.png'), DatasetDestination)

        oscip.plot.frequency_overview(PeriodicPower, FooofFrequencies, PeriodicPeaks, ...
            Scoring, ScoringIndexes, ScoringLabels, ScatterPlotDotSize, ScatterPlotDotTransparency, xLog, yLog)
        chART.save_figure(replace(['PeriodicPeaks_', File], '.mat', '.png'), DatasetDestination)

        figure
        oscip.plot.histogram_stages(squeeze(Slopes(11, :, :)), Scoring, ScoringLabels, ScoringIndexes)
        chART.save_figure(replace(['Slopes_', File], '.mat', '.png'), DatasetDestination)
    end
end