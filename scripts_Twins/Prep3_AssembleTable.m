clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Parameters

Parameters = twinParameters();
Paths = Parameters.Paths;
Destination = Paths.results;
Source = Paths.specparam;

Metadata = readtable(fullfile(Paths.Metadata, 'filelist_Twins.xls'));
Metadata.ID1 = regexprep(Metadata.ID1, '_\d+$', '');
Metadata.ID2 = regexprep(Metadata.ID2, '_\d+$', '');
nPairs = size(Metadata, 1);
ScoringLabels = Parameters.ScoringLabels;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);


RMChannels = [20 56 22 52 29 34 44 49 59 60];

TwinMetadata1 = setup_twin_metadata(Metadata, 1, BandLabels, ScoringLabels);
TwinMetadata2 = setup_twin_metadata(Metadata, 2, BandLabels, ScoringLabels);

SourceFiles = oscip.list_filenames(Source, '.mat');

for PairIdx = 1:nPairs
    Twin1 = Metadata.ID1{PairIdx};
    Twin2 = Metadata.ID2{PairIdx};

    if ~any(contains(SourceFiles, Twin1)) || ~any(contains(SourceFiles, Twin2))
        warning(['missing twins ', Twin1])
        continue
    end

    % twin 1
    load(fullfile(Source, Twin1), 'Artefacts', 'Scoring', 'ScoringIndexes', 'EpochPower', 'Frequencies', 'Chanlocs')


    TwinMetadata1 = extract_band_peaks(TwinMetadata1, PairIdx, EpochPower, Frequencies, Parameters, Scoring, ScoringIndexes, ScoringLabels, Artefacts, RMChannels);
    Amp = TwinMetadata1.R_PeakAmplitude_Iota(PairIdx);
    BW = TwinMetadata1.R_PeakBandwidth_Iota(PairIdx);

    Filename = Twin1;
    File = replace(Filename, '_', ' ');
    title([File, ' REM iota peak (', num2str(round(Amp, 2)), '+-',  num2str(round(BW, 1)), ' miV)'])
    chART.save_figure([Filename, '_REMpeak.png'], Source, Parameters.PlotProps.Manuscript)


    % twin2
    load(fullfile(Source, Twin2), 'Artefacts', 'Scoring', 'ScoringIndexes', 'EpochPower', 'Frequencies', 'Chanlocs')

    TwinMetadata2 = extract_band_peaks(TwinMetadata2, PairIdx, EpochPower, Frequencies, Parameters, Scoring, ScoringIndexes, ScoringLabels, Artefacts, RMChannels);
    Amp = TwinMetadata2.R_PeakAmplitude_Iota(PairIdx);
    BW = TwinMetadata2.R_PeakBandwidth_Iota(PairIdx);

    Filename = Twin2;
    File = replace(Filename, '_', ' ');
    title([File, ' REM iota peak (', num2str(round(Amp, 2)), '+-',  num2str(round(BW, 1)), ' miV)'])
    chART.save_figure([Filename, '_REMpeak.png'], Source, Parameters.PlotProps.Manuscript)

    disp(['Finished ', Twin1])
end

Metadata = [TwinMetadata1; TwinMetadata2];
writetable(Metadata, fullfile(Destination, 'TwinSpecparam.csv'))


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function Table = setup_twin_metadata(Metadata, TwinID, BandLabels, ScoringLabels)
Table = table();
Table.File = Metadata.(['ID', num2str(TwinID)]);

IDs = split(Table.File, '_');
Table.ID = IDs(:, 1);
Table.TwinID = repmat(TwinID, size(Table, 1), 1);
Table.PairedCode = (1:size(Metadata, 1))';
Table.Zygosity = Metadata.Zygosity;
Table.Sex = Metadata.Sex;
% Table = oscip.utils.setup_blank_columns(Table, {''}, ScoringLabels, {'Exponent'});
Table = oscip.utils.setup_blank_columns(Table, BandLabels, ScoringLabels, {'PeriodicPower', 'Peak'});

end


function Metadata = extract_band_peaks(Metadata, PairIdx, EpochPower, Frequencies, Parameters, Scoring, ScoringIndexes, ScoringLabels, Artefacts, RMChannels)

MinStageMinutes = Parameters.MinStageMinutes;
EpochLength = Parameters.EpochLength;
MinEpochs = ceil(MinStageMinutes*60/EpochLength);
Bands = Parameters.Bands;

BandLabels = fieldnames(Bands);

EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
EpochPower(RMChannels, :, :) = [];
EpochPowerCore = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

% KeepChannels = labels2indexes(Channels.coreEEG, Chanlocs);
% EpochPowerCore = EpochPower(KeepChannels, :, :);
% Chanlocs = Chanlocs(KeepChannels);


% compute periodic power for all channels and all stages
[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power(...
    EpochPowerCore, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);


% save periodic power
PowerBands = squeeze(mean(oscip.average.power_bands(PeriodicStagePower, Bands, FrequenciesPeriodic), 1, 'omitnan'));

Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), ...
    BandLabels, ScoringLabels, PowerBands, 'PeriodicPower');

% detect peaks in periodic power
PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FrequenciesPeriodic, Bands);

Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), ...
    BandLabels, ScoringLabels, PeaksByStageByBand, 'Peak');

figure('Units','centimeters','Position',[0 0 9 9])
oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==1, strcmp(BandLabels, 'Iota'))
end