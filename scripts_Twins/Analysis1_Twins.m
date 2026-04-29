% Analysis1_Twins: assembles all twin data from specparam .mat files.

% Inputs:  filelist_Twins.xls; Specparam .mat files
% Outputs: TwinSpecparam.csv, TwinSpecparam.mat (peak metadata per recording)
%          TwinData.mat (topographies, REM spectra, pair structure for figures)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = twinParameters();
Paths = Parameters.Paths;
Source = Paths.specparam;
Destination = Paths.Cache; 
RemoveChannels = Parameters.Channels.Remove;
Bands = Parameters.Bands;

BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);
ScoringLabels = Parameters.ScoringLabels;
ScoringIndexes = Parameters.ScoringIndexes;

nStages = numel(ScoringIndexes);
REMStage = 1;
MinEpochs = ceil(Parameters.MinStageData * 60 / Parameters.EpochLength);

FileMeta = readtable(fullfile(Paths.Metadata, 'filelist_Twins.xls'));
FileMeta.ID1 = regexprep(FileMeta.ID1, '_\d+$', '');
FileMeta.ID2 = regexprep(FileMeta.ID2, '_\d+$', '');
nPairs = size(FileMeta, 1);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

TwinMetadata1 = setup_twin_metadata(FileMeta, 1, BandLabels, ScoringLabels);
TwinMetadata2 = setup_twin_metadata(FileMeta, 2, BandLabels, ScoringLabels);
 % CLAUDETODO: change how the data is saved everywhere, so that the matrices are nPairs x 2 x ... with the second dimension holding each twin. This way all the other scripts can loop over each twin. Save metadata tables into a struct called MetadataStruct.Twin1 and Twin2, and then you can select the metadata with a loop as well using MetadataStruct.(['Twin', num2str(TwinIdx)]). 

Top10ChannelsREMBands1 = nan(nPairs, nBands, 10); % don't include these; they will not be needed for the twin analyses
Top10ChannelsREMBands2 = Top10ChannelsREMBands1;

SourceFiles = oscip.list_filenames(Source, '.mat');
FrequenciesPeriodic = [];
RefChanlocs = [];

PeriodicTopographies1 = [];   % preallocated on first valid recording CLAUDETODO: to reduce lines of code, make the if stateemnt if exists(X, 'var') and remove this preallocation
PeriodicTopographies2 = [];
PowerTopographies1 = [];
PowerTopographies2 = [];
SpectraAll1 = cell(nPairs, 1);
SpectraAll2 = SpectraAll1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Main loop

for PairIdx = 1:nPairs
    for TwinIdx = 1:2
        TwinFile = FileMeta.(['ID', num2str(TwinIdx)]){PairIdx};

        if ~any(contains(SourceFiles, TwinFile))
            warning('Missing: %s', TwinFile)
            continue
        end

        load(fullfile(Source, TwinFile), 'EpochPower', 'Frequencies', ...
            'PeriodicPower', 'FrequenciesPeriodic', ...
            'Artefacts', 'Scoring', 'Chanlocs', 'Exponents', 'Offsets')

        EpochPower = sprep.remove_artefacts(EpochPower, Artefacts);
        Exponents = sprep.remove_artefacts(Exponents, Artefacts);
        Offsets = sprep.remove_artefacts(Offsets, Artefacts);
        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
        EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

        KeepCh = setdiff(1:size(EpochPower, 1), RemoveChannels);
        EpochPower = EpochPower(KeepCh, :, :);
        PeriodicPower = PeriodicPower(KeepCh, :, :);
        Exponents = Exponents(KeepCh, :);
        Offsets = Offsets(KeepCh, :);
        RecChanlocs = Chanlocs(KeepCh);

        if isempty(EpochPower) || isempty(PeriodicPower); continue; end

        if isempty(PeriodicTopographies1)
            nCh = numel(KeepCh);
            PeriodicTopographies1 = nan(nPairs, nCh, nStages, nBands); % CLAUDETODO preallocation should be at top of script, not here
            PeriodicTopographies2 = PeriodicTopographies1;
            PowerTopographies1 = PeriodicTopographies1;
            PowerTopographies2 = PeriodicTopographies1;
            RefChanlocs = RecChanlocs;
        end

        %%% Peak detection (stage-averaged FOOOF, same approach as Prep3)
        [PeriodicStagePower, FreqPeriodic] = oscip.compute.periodic_stage_power( ...
            EpochPower, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
            Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, ...
            Parameters.FOOOF.MeanSmoothSpan);

        PowerBands = squeeze(oscip.average.power_band_by_stage( ...
            mean(log10(EpochPower), 1, 'omitnan'), Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs)); % CLAUDETODO: don't bother with epoch power at all; it won't be used 
        PeriodicPowerBands = squeeze(mean( ...
            oscip.average.power_bands(PeriodicStagePower, Bands, FreqPeriodic), 1, 'omitnan'));
        ExponentByStage = squeeze(oscip.average.stages( ...
            mean(Exponents, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
        OffsetByStage = squeeze(oscip.average.stages( ...
            mean(Offsets, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
        PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FreqPeriodic, Bands);
        Top10Ch = top_channels_per_band(PeriodicStagePower, FreqPeriodic, PeaksByStageByBand, BandLabels, RecChanlocs); % CLAUDETODO: remove

        %%% Topographies — [nCh x nStages x nBands], all bands (Analysis4 format)
        PerioTopo = oscip.average.power_band_by_stage( ...
            PeriodicPower, Scoring, ScoringIndexes, FrequenciesPeriodic, Bands, MinEpochs); % instead of periodic power topography, identify the custom bands, and use those (see scripts4/Analysis... for inspiration)
        PowerTopo = oscip.average.power_band_by_stage( ...
            log10(EpochPower), Scoring, ScoringIndexes, Frequencies, Bands, MinEpochs); % CLAUDETODO: dont bother with power topo, its not needed. Only run topography on custom peak

        %%% Channel-averaged REM spectrum
        REMEpochs = Scoring == REMStage;
        if any(REMEpochs)
            REMSpectrum = squeeze(mean(mean(PeriodicPower(:, REMEpochs, :), 2, 'omitnan'), 1, 'omitnan')); % CLAUDETOD: just use Spectra(PairIdx, TwinIdx, :) = mean(PeriodicStagePower(:, 5, :), 1, 'omitnan');
        else
            REMSpectrum = []; %CLAUDETODO: no! see comment above
        end

        %%% Store by twin number
        if TwinIdx == 1
            TwinMetadata1 = fill_table_rows(TwinMetadata1, PairIdx, BandLabels, ScoringLabels, ...
                PowerBands, PeriodicPowerBands, ExponentByStage, OffsetByStage, PeaksByStageByBand);
            Top10ChannelsREMBands1(PairIdx, :, :) = Top10Ch;
            PeriodicTopographies1(PairIdx, :, :, :) = PerioTopo;
            PowerTopographies1(PairIdx, :, :, :) = PowerTopo;
            SpectraAll1{PairIdx} = REMSpectrum;
        else
            TwinMetadata2 = fill_table_rows(TwinMetadata2, PairIdx, BandLabels, ScoringLabels, ...
                PowerBands, PeriodicPowerBands, ExponentByStage, OffsetByStage, PeaksByStageByBand);
            Top10ChannelsREMBands2(PairIdx, :, :) = Top10Ch;
            PeriodicTopographies2(PairIdx, :, :, :) = PerioTopo;
            PowerTopographies2(PairIdx, :, :, :) = PowerTopo;
            SpectraAll2{PairIdx} = REMSpectrum;
        end
    end

    disp(['Pair ', num2str(PairIdx), '/', num2str(nPairs)])
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Assemble % CLAUDETODO: no longer assemble this way, see previous
%%% comment about twin pairs

Metadata = [TwinMetadata1; TwinMetadata2]; % CLAUDETODO: as indicated before, use structure to hold on to both tables
Top10ChannelsREMBands = cat(1, Top10ChannelsREMBands1, Top10ChannelsREMBands2);
PeriodicTopographies = cat(1, PeriodicTopographies1, PeriodicTopographies2);   % [nRecordings x nCh x nStages x nBands]
PowerTopographies = cat(1, PowerTopographies1, PowerTopographies2);
SpectraAll = [SpectraAll1; SpectraAll2];
Chanlocs = RefChanlocs;

Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);

MZ1 = Metadata(Metadata.Zygosity == 1 & Metadata.TwinID == 1, :); % CLAUDETODO: dont dot any of this; minimize how many variables gets saved, and this sort of thing should be done in the Figure and stats scripts
MZ2 = Metadata(ismember(Metadata.PairedCode, MZ1.PairedCode) & Metadata.TwinID == 2, :);
DZ1 = Metadata(Metadata.Zygosity == 2 & Metadata.TwinID == 1, :);
DZ2 = Metadata(ismember(Metadata.PairedCode, DZ1.PairedCode) & Metadata.TwinID == 2, :);

PairCodes = [unique(MZ1.PairedCode); unique(DZ1.PairedCode)]; % CLAUDETODO: like comment before, don't do this here.
PairCodes(PairCodes == 25) = [];
nMZ = numel(unique(MZ1.PairedCode));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Save

writetable(Metadata, fullfile(Destination, 'TwinSpecparam.csv'))
save(fullfile(Destination, 'TwinSpecparam.mat'), ...
    'Metadata', 'Top10ChannelsREMBands', 'ScoringLabels', 'ScoringIndexes', 'BandLabels')

save(fullfile(Destination, 'TwinData.mat'), ...
    'Metadata', 'MZ1', 'MZ2', 'DZ1', 'DZ2', 'PairCodes', 'nMZ', ...
    'PeriodicTopographies', 'PowerTopographies', ...
    'Bands', 'BandLabels', 'ScoringLabels', 'ScoringIndexes', ...
    'SpectraAll', 'FrequenciesPeriodic', 'Chanlocs')

disp('Done. Saved TwinSpecparam.csv/.mat and TwinData.mat')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Meta = fill_table_rows(Meta, PairIdx, BandLabels, ScoringLabels, ...
    PowerBands, PeriodicPowerBands, ExponentByStage, OffsetByStage, PeaksByStageByBand)
Meta(PairIdx, :) = oscip.utils.fill_table_row(Meta(PairIdx, :), BandLabels, ScoringLabels, PowerBands, 'Power');
Meta(PairIdx, :) = oscip.utils.fill_table_row(Meta(PairIdx, :), BandLabels, ScoringLabels, PeriodicPowerBands, 'PeriodicPower');
Meta(PairIdx, :) = oscip.utils.fill_table_row(Meta(PairIdx, :), [], ScoringLabels, ExponentByStage, 'Exponent');
Meta(PairIdx, :) = oscip.utils.fill_table_row(Meta(PairIdx, :), [], ScoringLabels, OffsetByStage, 'Offset');
Meta(PairIdx, :) = oscip.utils.fill_table_row(Meta(PairIdx, :), BandLabels, ScoringLabels, PeaksByStageByBand, 'Peak');
end

function Table = setup_twin_metadata(FileMeta, TwinID, BandLabels, ScoringLabels)
Table = table();
Table.File = FileMeta.(['ID', num2str(TwinID)]);
IDs = split(Table.File, '_');
Table.ID = IDs(:, 1);
Table.TwinID = repmat(TwinID, size(Table, 1), 1);
Table.PairedCode = (1:size(FileMeta, 1))';
Table.Zygosity = FileMeta.Zygosity;
Table.Sex = FileMeta.Sex;
Table = oscip.utils.setup_blank_columns(Table, [], ScoringLabels, {'Exponent', 'Offset'});
Table = oscip.utils.setup_blank_columns(Table, BandLabels, ScoringLabels, {'Power', 'PeriodicPower', 'Peak'});
end

function Top10Channels = top_channels_per_band(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, BandLabels, Chanlocs)
REMIdx = 5;
nBands = numel(BandLabels);
Top10Channels = nan(nBands, 10);
for BandIdx = 1:nBands
    FreqIdx = dsearchn(FrequenciesPeriodic', PeaksByStageByBand(REMIdx, BandIdx, 1));
    [~, Top10Idx] = maxk(PeriodicStagePower(:, REMIdx, FreqIdx), 10);
    Top10Channels(BandIdx, :) = indexes2labels(Top10Idx, Chanlocs);
end
end
