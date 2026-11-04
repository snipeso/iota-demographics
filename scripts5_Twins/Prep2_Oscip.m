clear
clc
close all


Parameters = twinParameters();
Paths = Parameters.Paths;
Refresh = false;

Source = Paths.Assembled;
Destination = Paths.Specparam;

ParametersFOOOF = Parameters.FOOOF;
MaxChannelsToInterpolate = Parameters.MaxChannelsToInterpolate;
MinTime = Parameters.MinChannelData;
EpochLength = Parameters.EpochLength;
MinEpochs = MinTime*60/EpochLength;

MinGapTime = Parameters.MinGap;
MinGapEpochs = MinGapTime*60/EpochLength;

AdditionalParameters = struct();
AdditionalParameters.peak_width_limits = Parameters.FOOOF.peak_width_limits;

ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;

Files = oscip.list_filenames(Source, '.mat');

for FileIdx = 1:numel(Files)

    File = Files{FileIdx};

    if exist(fullfile(Destination, File), 'file') && ~Refresh
        disp(['Already did ', File])
        continue
    end

    load(fullfile(Source, File), 'EpochPower', 'Scoring', 'Time', 'Frequencies', 'Chanlocs')

    % remove last 4 channels 
    EpochPower = EpochPower(1:60, :, :);

    Scoring = oscip.utils.fix_off_by_one_scoring(Scoring, size(EpochPower, 2), 2);

    if all(isnan(Scoring))
        disp(['Skipping for bad scoring ', File])
        continue
    end
    
    SmoothPower = oscip.smooth_spectrum_median(EpochPower, Frequencies, Parameters.FOOOF.MedianSmoothSpan); % this also jumps over quick spikes in the power spectrum from small types of line noise
    SmoothPower = oscip.smooth_spectrum(SmoothPower, Frequencies, Parameters.FOOOF.MeanSmoothSpan); % better for fooof if the spectra are smooth, since it needs to fit fewer gaussians

    [Exponents, Offsets, FrequenciesPeriodic, PeriodicPeaks, PeriodicPower, Errors, RSquared] ...
        = oscip.fit_fooof_multidimentional_matlab(SmoothPower, Frequencies, Parameters.FOOOF.FrequencyRange, AdditionalParameters);

    %%% detect artefacts
    [ActualArtefacts, AllArtefacts, ArtefactLabels] = specparam_artefact_detection( ...
        Exponents, Offsets,  Errors, RSquared, ParametersFOOOF);

    Artefacts = remove_bad_epochs_and_channels(ActualArtefacts, Chanlocs, MaxChannelsToInterpolate, MinEpochs, MinGapEpochs);

    save(fullfile(Destination, File), 'EpochLength', 'EpochPower', 'Frequencies', 'SmoothPower',...
        'Exponents', 'Offsets', 'FrequenciesPeriodic', 'PeriodicPeaks', 'PeriodicPower', ...
        'Errors', 'RSquared', 'Chanlocs', 'Scoring', 'ScoringIndexes', 'ScoringLabels', 'Time', ...
        'ActualArtefacts', 'Artefacts', 'AllArtefacts', 'ArtefactLabels', 'Parameters')
    close all
    diagnostic_plots(PeriodicPower, FrequenciesPeriodic, EpochLength, ...
        Exponents, PeriodicPeaks, Artefacts, Scoring, ScoringIndexes, ScoringLabels, ...
        File, Destination)
     sprep.diagnose.removed_data(AllArtefacts, ArtefactLabels, Time*60*60, Destination, ['Artefacts', File]);

end
