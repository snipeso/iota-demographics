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
nBands = numel(BandLabels);


TwinMetadata1 = setup_twin_metadata(Metadata, 1, BandLabels, ScoringLabels);
TwinMetadata2 = setup_twin_metadata(Metadata, 2, BandLabels, ScoringLabels);

Top10ChannelsREMBands1 = nan(nPairs, nBands, 10);
Top10ChannelsREMBands2 = nan(nPairs, nBands, 10);

SourceFiles = oscip.list_filenames(Source, '.mat');

for PairIdx = 1:nPairs
    
    Twin1 = Metadata.ID1{PairIdx};
    Twin2 = Metadata.ID2{PairIdx};

    if ~any(contains(SourceFiles, Twin1)) || ~any(contains(SourceFiles, Twin2))
        warning(['missing twins ', Twin1])
        continue
    end

    % twin 1
    load(fullfile(Source, Twin1), 'Artefacts', 'Scoring', 'ScoringIndexes', ...
        'EpochPower', 'Frequencies', 'Chanlocs', 'Exponents', 'Offsets')

    close all
    figure('Units', 'centimeters', 'Position', [0 0 16 7])

    chART.sub_plot([], [1 2], [1 1], [], 'true', '', Parameters.PlotProps.Manuscript);

    [TwinMetadata1, Top10ChannelsREMBands1(PairIdx, :, :)] = extract_band_peaks( ...
        TwinMetadata1, PairIdx, EpochPower, Frequencies, Parameters, ...
        Scoring, ScoringIndexes, ScoringLabels, Artefacts, Chanlocs, Exponents, Offsets);
    Amp = TwinMetadata1.R_PeakAmplitude_Iota(PairIdx);
    BW  = TwinMetadata1.R_PeakBandwidth_Iota(PairIdx);

    Filename = Twin1;
    File = replace(Filename, '_', ' ');
    title(['Twin 1 REM peak (', num2str(round(Amp, 2)), '+-', num2str(round(BW, 1)), ' miV)'])


    % twin 2
    load(fullfile(Source, Twin2), 'Artefacts', 'Scoring', 'ScoringIndexes', ...
        'EpochPower', 'Frequencies', 'Chanlocs', 'Exponents', 'Offsets')

    chART.sub_plot([], [1 2], [1 2], [], 'true', '', Parameters.PlotProps.Manuscript);

    [TwinMetadata2, Top10ChannelsREMBands2(PairIdx, :, :)] = extract_band_peaks( ...
        TwinMetadata2, PairIdx, EpochPower, Frequencies, Parameters, ...
        Scoring, ScoringIndexes, ScoringLabels, Artefacts, Chanlocs, Exponents, Offsets);
    Amp = TwinMetadata2.R_PeakAmplitude_Iota(PairIdx);
    BW  = TwinMetadata2.R_PeakBandwidth_Iota(PairIdx);

    Filename = Twin2;
    File = replace(Filename, '_', ' ');
    title([File, ' REM peak (', num2str(round(Amp, 2)), '+-', num2str(round(BW, 1)), ' miV)'])
    chART.save_figure([Filename, '_REMpeak.png'], Source, Parameters.PlotProps.Manuscript)

    disp(['Finished ', Twin1])
end

Metadata = [TwinMetadata1; TwinMetadata2];
Top10ChannelsREMBands = cat(1, Top10ChannelsREMBands1, Top10ChannelsREMBands2);

writetable(Metadata, fullfile(Destination, 'TwinSpecparam.csv'))
save(fullfile(Destination, 'TwinSpecparam.mat'), 'Metadata', 'Top10ChannelsREMBands', 'ScoringLabels', 'ScoringIndexes', 'BandLabels')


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
Table = oscip.utils.setup_blank_columns(Table, [], ScoringLabels, {'Exponent', 'Offset'});
Table = oscip.utils.setup_blank_columns(Table, BandLabels, ScoringLabels, {'Power', 'PeriodicPower', 'Peak'});
end


function [Metadata, Top10Channels] = extract_band_peaks( ...
    Metadata, PairIdx, EpochPower, Frequencies, Parameters, ...
    Scoring, ScoringIndexes, ScoringLabels, Artefacts, Chanlocs, Exponents, Offsets)

MinEpochs  = ceil(Parameters.MinStageMinutes * 60 / Parameters.EpochLength);
Bands      = Parameters.Bands;
BandLabels = fieldnames(Bands);
RemoveChannels = Parameters.Channels.Remove;

%%% clean data
EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
Exponents  = sprep.remove_artefacts(Exponents,  Artefacts);
Offsets    = sprep.remove_artefacts(Offsets,    Artefacts);

KeepChannels = setdiff(1:size(EpochPower, 1), RemoveChannels);
EpochPower = EpochPower(KeepChannels, :, :);
Exponents  = Exponents(KeepChannels, :);
Offsets    = Offsets(KeepChannels, :);
Chanlocs   = Chanlocs(KeepChannels);

EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

%%% log-power per band and stage
PowerBands = squeeze(oscip.average.power_band_by_stage(mean(log(EpochPower), 1, 'omitnan'), ...
    Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs));
Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), BandLabels, ScoringLabels, PowerBands, 'Power');

%%% periodic power per band and stage
[PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power( ...
    EpochPower, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
    Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

PeriodicPowerBands = squeeze(mean(oscip.average.power_bands(PeriodicStagePower, Bands, FrequenciesPeriodic), 1, 'omitnan'));
Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), BandLabels, ScoringLabels, PeriodicPowerBands, 'PeriodicPower');

%%% aperiodic parameters per stage
ExponentByStage = squeeze(oscip.average.stages(mean(Exponents, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
OffsetByStage   = squeeze(oscip.average.stages(mean(Offsets,   1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), [], ScoringLabels, ExponentByStage, 'Exponent');
Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), [], ScoringLabels, OffsetByStage,   'Offset');

%%% peak detection
PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FrequenciesPeriodic, Bands);
Metadata(PairIdx, :) = oscip.utils.fill_table_row(Metadata(PairIdx, :), BandLabels, ScoringLabels, PeaksByStageByBand, 'Peak');

%%% top 10 channels per band at REM peak frequency
Top10Channels = top_channels_per_band(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, BandLabels, Chanlocs);

%%% diagnostic plot
oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes == 1, strcmp(BandLabels, 'Iota'))
end


function Top10Channels = top_channels_per_band(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, BandLabels, Chanlocs)
% For each band, finds the 10 channels with highest periodic power at the
% REM peak frequency and returns their numeric channel labels.

REMIdx = 5;
nBands = numel(BandLabels);
Top10Channels = nan(nBands, 10);
for BandIdx = 1:nBands
    [~, Top10Indexes] = maxk(PeriodicStagePower(:, REMIdx, dsearchn(FrequenciesPeriodic', PeaksByStageByBand(REMIdx, BandIdx, 1))), 10);
    Top10Channels(BandIdx, :) = indexes2labels(Top10Indexes, Chanlocs);
end
end
