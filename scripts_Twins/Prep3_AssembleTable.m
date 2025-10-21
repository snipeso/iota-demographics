clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Parameters

Parameters = twinParameters();
Paths = Parameters.Paths;
Destination = Paths.results;
Source = Paths.specparam;

Metadata = readtable(Paths.metadata);
Metadata.ID1 = replace(Metadata.ID1, 'time1_', 'time');
Metadata.ID2 = replace(Metadata.ID2, 'time1_', 'time');
nPairs = size(Metadata, 1);
ScoringLabels = Parameters.ScoringLabels;
% Bands = Parameters.Bands;
Bands = struct();
Bands.Sigma = [9 16];
Bands.Iota = [25 40];
BandLabels = fieldnames(Bands);

MinStageData = Parameters.MinStageData;
EpochLength = Parameters.EpochLength;
MinEpochs = ceil(MinStageData*60/EpochLength);

RMChannels = [20 56 22 52 29 34 44 49 59:64];

TwinMetadata1 = setup_twin_metadata(Metadata, 1, BandLabels, ScoringLabels);
TwinMetadata2 = setup_twin_metadata(Metadata, 2, BandLabels, ScoringLabels);


CustomPeakSettings = oscip.default_settings();
CustomPeakSettings.PeakBandwidthMin = .5;
CustomPeakSettings.PeakBandwidthMax = 12;
CustomPeakSettings.DistributionBandwidthMax = 12;

SourceFiles = oscip.list_filenames(Source, '.mat');

load('chanLocs.mat', 'eloc')

for PairIdx = 1:nPairs
    Twin1 = Metadata.ID1{PairIdx};
    Twin2 = Metadata.ID2{PairIdx};

    if ~any(contains(SourceFiles, Twin1)) || ~any(contains(SourceFiles, Twin2))
        warning(['missing twins ', Twin1])
        continue
    end

    % twin 1
    load(fullfile(Source, Twin1), 'PeriodicPower', 'FrequenciesPeriodic',  'Exponents', 'Artefacts', 'Scoring', 'ScoringIndexes', 'PeriodicPeaks', 'EpochPower', 'Frequencies')

  [PeriodicPower, Exponents, PeriodicPeaks, EpochPower] = polish_data(PeriodicPower, Exponents, PeriodicPeaks, EpochPower, Artefacts, RMChannels);

    TwinMetadata1 = update_table(TwinMetadata1, PairIdx, PeriodicPower, FrequenciesPeriodic, Exponents, PeriodicPeaks, EpochPower, Frequencies,...
        MinEpochs, Bands, Scoring, ScoringIndexes, ScoringLabels, CustomPeakSettings);

    % twin2
    load(fullfile(Source, Twin2), 'PeriodicPower', 'FrequenciesPeriodic',  'Exponents', 'Artefacts', 'Scoring', 'ScoringIndexes', 'PeriodicPeaks', 'EpochPower', 'Frequencies')

   [PeriodicPower, Exponents, PeriodicPeaks, EpochPower] = polish_data(PeriodicPower, Exponents, PeriodicPeaks, EpochPower, Artefacts, RMChannels);

    TwinMetadata2 = update_table(TwinMetadata2, PairIdx, PeriodicPower, FrequenciesPeriodic, Exponents,PeriodicPeaks, EpochPower, Frequencies, ...
        MinEpochs, Bands, Scoring, ScoringIndexes, ScoringLabels, CustomPeakSettings);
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
Table = oscip.utils.setup_blank_columns(Table, {''}, ScoringLabels, {'Exponent'});
Table = oscip.utils.setup_blank_columns(Table, BandLabels, ScoringLabels, {'PeriodicPower', 'Peak'});

end

function [Power, Exponents, PeriodicPeaks, EpochPower] = polish_data(Power, Exponents, PeriodicPeaks, EpochPower, Artefacts, RMChannels)

% remove artefacts
Power = sprep.remove_artefacts(Power, Artefacts);
EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
Exponents = sprep.remove_artefacts(Exponents, Artefacts);
PeriodicPeaks = sprep.remove_artefacts(PeriodicPeaks, Artefacts);

Power(RMChannels, :, :) = [];
EpochPower(RMChannels, :, :) = [];
Exponents(RMChannels, :, :) = [];
PeriodicPeaks(RMChannels, :, :) = [];

% average across channels
Power = mean(Power, 1, 'omitnan');
Exponents = mean(Exponents, 1, 'omitnan');
end


function Table = update_table(Table, RowIdx, PeriodicPower, FrequenciesPeriodic, Exponents, PeriodicPeaks, EpochPower, Frequencies, ...
    MinEpochs, Bands, Scoring, ScoringIndexes, ScoringLabels, CustomPeakSettings)

%%% epoch power detect iota
   SigmaPeaks = detect_iota_peaks_by_stage(EpochPower, Frequencies, Scoring, ScoringIndexes, Bands.Sigma, false);
   IotaPeaks = detect_iota_peaks_by_stage(EpochPower, Frequencies, Scoring, ScoringIndexes, Bands.Iota, true);
PeriodicPeaksByStage = permute(cat(3, SigmaPeaks, IotaPeaks), [1 3 2]);


   Table(RowIdx, :) = oscip.utils.fill_table_row(Table(RowIdx, :), ...
    fieldnames(Bands), ScoringLabels, PeriodicPeaksByStage, 'Peak');

%%% periodic power

% average into bands
PeriodicPowerBands = squeeze(oscip.average_power_band_by_stage(PeriodicPower, ...
    Scoring, ScoringIndexes, FrequenciesPeriodic, Bands, MinEpochs));


% update table
Table(RowIdx, :) = oscip.utils.fill_table_row(Table(RowIdx, :), ...
    fieldnames(Bands), ScoringLabels, PeriodicPowerBands, 'PeriodicPower');


% %%% periodic peaks % TODO later
% PeriodicPeaksByStage = oscip.peak_by_stage_by_band(PeriodicPeaks, Bands, Scoring, ScoringIndexes, CustomPeakSettings);
% 
% Table(RowIdx, :) = oscip.utils.fill_table_row(Table(RowIdx, :), ...
%     fieldnames(Bands), ScoringLabels, PeriodicPeaksByStage, 'Peak');


%%% exponents
ExponentsAveraged = squeeze(oscip.utils.average_stages(Exponents, ...
    Scoring, ScoringIndexes, MinEpochs))';

Table(RowIdx, :) = oscip.utils.fill_table_row(Table(RowIdx, :), ...
    {''}, ScoringLabels, ExponentsAveraged, 'Exponent');

end
