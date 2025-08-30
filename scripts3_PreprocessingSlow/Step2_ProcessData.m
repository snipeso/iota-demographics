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

FrequencyRange = [5 45]; % frequencies over which to fit the model
MaxError = Parameters.FOOOF.MaxError;
MinRSquared = Parameters.FOOOF.MinRSquared;

SourceEEG = Paths.ICAProcessed;
DestinationPath = Paths.Final;
SigmaDefault = [11 16];
IotaDefault = [26 38];

Bandwidth = 1;
MeanSmoothSpanSigma = 3;
MeanSmoothSpanIota = 6;

WindowLength = 4; % seconds; should be multiple of epochlength, otherwise epoch edges will no longer be ignored

PlotProps = chART.load_plot_properties();
PlotProps.External.EEGLAB.TopoRes = 150;
PlotProps.Colorbar.Location = 'eastoutside';
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% run

Files = oscip.list_filenames(SourceEEG);
nParticipants = numel(Files);

for FileIdx = 1:nParticipants


    Filename = Files{FileIdx};
    DestinationNREMPath = fullfile(DestinationPath, rename_file(Filename, 'N2'));
    DestinationREMPath = fullfile(DestinationPath, rename_file(Filename, 'REM'));

    if ~Refresh && exist(DestinationNREMPath, 'file')
        disp(['Already did ', Filename])
        continue
    end

    % load in EEG
    load(fullfile(SourceEEG, Filename), 'NREMEEG', 'REMEEG')

    if isempty(NREMEEG.data) || isempty(REMEEG.data)
        continue
    end

    % find peak frequencies
        [REMEEG, REMExponents, REMOffsets, FrequenciesPeriodic, REMPeriodicPower, REMEpochPower] = ...
        compute_specparam(REMEEG, FrequencyRange, MeanSmoothSpanIota);
       
    Iota = find_custom_band(REMPeriodicPower, FrequenciesPeriodic, IotaDefault, Bandwidth);
%%
    [NREMEEG, NREMExponents, NREMOffsets, FrequenciesPeriodic, NREMPeriodicPower, NREMEpochPower, Frequencies] = ...
        compute_specparam(NREMEEG, FrequencyRange, MeanSmoothSpanSigma);
    Sigma = find_custom_band(NREMPeriodicPower, FrequenciesPeriodic, SigmaDefault, Bandwidth);

    % last chance to remove and interpolate artefact channels


    % %%
    % chop up into epochs
    NREMEEG = epoch_data(NREMEEG, WindowLength);
    REMEEG = epoch_data(REMEEG, WindowLength);
%%
    % save
    save_data(DestinationNREMPath, NREMEEG, Sigma, Iota, NREMExponents, NREMOffsets, FrequenciesPeriodic, NREMPeriodicPower)
    save_data(DestinationREMPath, REMEEG, Sigma, Iota, REMExponents, REMOffsets, FrequenciesPeriodic, REMPeriodicPower)

    %%

    % plot
    close all
    figure('Units','centimeters', 'Position',[0 0 20 15])
    subplot(2, 2, 1:2)
    hold on

    Power = squeeze(mean(NREMEpochPower, 2, 'omitnan'));
    plot(Frequencies, Power, 'Color', [.7 .1 .1 .1])

    Power = squeeze(mean(REMEpochPower, 2, 'omitnan'));
    plot(Frequencies, Power, 'Color', [.1 .1 .7 .1])

    set(gca, 'xScale', 'log', 'yscale', 'log', 'xlim', [5 45]);
    YLims = ylim;
    plot([Sigma(1), Sigma(1)], YLims, 'Color','k')
    plot([Sigma(2), Sigma(2)], YLims, 'Color','k')
    plot([Iota(1), Iota(1)], YLims, 'Color','k')
    plot([Iota(2), Iota(2)], YLims, 'Color','k')

    subplot(2, 2, 3)
    BandPoints = dsearchn(FrequenciesPeriodic', Sigma');
    Power = squeeze(mean(NREMEpochPower, 2, 'omitnan'));
    chART.plot.eeglab_topoplot(mean(Power(:, BandPoints(1):BandPoints(2)), 2), NREMEEG.chanlocs, [], [], 'power', 'Linear', PlotProps)
    title('Sigma')

    subplot(2, 2, 4)
    Power = squeeze(mean(REMEpochPower, 2, 'omitnan'));
    BandPoints = dsearchn(FrequenciesPeriodic', Iota');
    chART.plot.eeglab_topoplot(mean(Power(:, BandPoints(1):BandPoints(2)), 2), REMEEG.chanlocs, [], [], 'power', 'Linear', PlotProps)
    title('Iota')

    chART.save_figure(replace(Filename, '.mat', '.png'), DestinationPath)
end



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function save_data(DestinationPath, EEG, Sigma, Iota, Exponents, Offsets, FrequenciesPeriodic, PeriodicPower)

Chanlocs = EEG.chanlocs;
Data = eeglab2fieldtrip(EEG, 'raw', 'none');
Data = rmfield(Data, 'trialinfo');
save(DestinationPath, 'Data', 'Sigma', 'Iota', 'Exponents', 'Offsets', 'FrequenciesPeriodic', 'PeriodicPower', 'Chanlocs');
end



function [EEG, Exponents, Offsets, FrequenciesPeriodic, PeriodicPower, EpochPower, Frequencies] = ...
    compute_specparam(EEG, FrequencyRange, MeanSmoothSpan)
AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = [.5 12];

WelchWindowLength = 4;
WelchOverlap = .5;
EpochLength = 20;

% calculate power
[EpochPower, Frequencies] = oscip.compute_power_on_epochs(EEG.data, ...
    EEG.srate, EpochLength, WelchWindowLength, WelchOverlap);

% smooth signal so FOOOF works more smoothly
SmoothPower = oscip.smooth_spectrum(EpochPower, Frequencies, MeanSmoothSpan); % better for fooof if the spectra are smooth, since it needs to fit fewer gaussians

% run specparam
[Exponents, Offsets, FrequenciesPeriodic, ~, PeriodicPower] ...
    = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, FrequencyRange, AdditionalParameters);

% use exponents to detect final artefacts
Artefacts = oscip.detect.outlier_exponents(Exponents);
Artefacts = sprep.adjust_artefacts_for_holes(Artefacts, EEG.chanlocs);

MaxChannelsToInterpolate = 10;
TossEpochs = sum(Artefacts, 1) > MaxChannelsToInterpolate;

% clean data
[EEG, ~, InterpolatedArtefacts] = sprep.interpolate_artefacts(EEG, Artefacts, EpochLength, MaxChannelsToInterpolate); % NB, its fine if there's a hole, too late now

EEG = sprep.eeg.cut_out_artefacts(EEG, TossEpochs, EpochLength);
Exponents(InterpolatedArtefacts) = nan;
Exponents(:, TossEpochs) = [];
Offsets(InterpolatedArtefacts) = nan;
Offsets(:, TossEpochs) = [];
PeriodicPower = sprep.remove_artefacts(PeriodicPower, InterpolatedArtefacts);
PeriodicPower(:, TossEpochs, :) = [];
EpochPower = sprep.remove_artefacts(EpochPower, InterpolatedArtefacts);
EpochPower(:, TossEpochs, :) = [];

end


function PeakRange = find_custom_band(PeriodicPower, FrequenciesPeriodic, Band, Bandwidth)

PeriodicPower = squeeze(mean(mean(PeriodicPower, 2, 'omitnan'), 1, 'omitnan'))';

Peak = oscip.find_closest_peak(PeriodicPower, FrequenciesPeriodic, mean(Band));

if Peak(1) < Band(1) || Peak(1) > Band(2)
    PeakRange = Band;
end

PeakRange = Peak(1) + [-Bandwidth, Bandwidth];
PeakRange = round(PeakRange, 1);
end



function NewFilename = rename_file(OldFilename, Category)

Parts = split(OldFilename, '_');

NewFilename = [Parts{1}, '_Sources_', Category, '.mat'];

end

function EEG = epoch_data(EEG, WindowLength)

fs = EEG.srate;
Window = WindowLength*fs; % NB no longer next pow2

% create event markers in the EEG
Points = size(EEG.data, 2);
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
