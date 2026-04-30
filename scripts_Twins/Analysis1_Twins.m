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
Source = Paths.Specparam;
Destination = Paths.Cache;
RemoveChannels = Parameters.Channels.Remove;
Bands = Parameters.Bands;

BandLabels = fieldnames(Bands);
nBands = numel(BandLabels);
ScoringLabels = Parameters.ScoringLabels;
ScoringIndexes = Parameters.ScoringIndexes;

nStages = numel(ScoringIndexes);
REMStage = 1;
REMStageIdx = find(ScoringIndexes == REMStage);
MinEpochs = ceil(Parameters.MinStageData * 60 / Parameters.EpochLength);

FileMeta = readtable(fullfile(Paths.Metadata, 'filelist_Twins.xls'));
FileMeta.ID1 = regexprep(FileMeta.ID1, '_\d+$', '');
FileMeta.ID2 = regexprep(FileMeta.ID2, '_\d+$', '');
nPairs = size(FileMeta, 1);

PlotProps = Parameters.PlotProps.Manuscript;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup

MetadataStruct.Twin1 = setup_twin_metadata(FileMeta, 1, BandLabels, ScoringLabels);
MetadataStruct.Twin2 = setup_twin_metadata(FileMeta, 2, BandLabels, ScoringLabels);

SourceFiles = oscip.list_filenames(Source, '.mat');
RefChanlocs = [];


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Main loop

for PairIdx = 8 %1:nPairs

    close all
    figure('Units','centimeters','Position',[0 0 17 6])

    for TwinIdx = 1:2
        TwinField = ['Twin', num2str(TwinIdx)];
        TwinFile = FileMeta.(['ID', num2str(TwinIdx)]){PairIdx};

        if ~any(contains(SourceFiles, TwinFile))
            warning('Missing: %s', TwinFile)
            continue
        end

        load(fullfile(Source, TwinFile), 'EpochPower', 'Frequencies', ...
            'PeriodicPower', 'FrequenciesPeriodic', ...
            'Artefacts', 'Scoring', 'Chanlocs', 'Exponents', 'Offsets')

        EpochPower    = sprep.remove_artefacts(EpochPower, Artefacts);
        Exponents     = sprep.remove_artefacts(Exponents, Artefacts);
        Offsets       = sprep.remove_artefacts(Offsets, Artefacts);
        PeriodicPower = sprep.remove_artefacts(PeriodicPower, Artefacts);
        EpochPower    = oscip.utils.adjust_negatives_smoothed_power(EpochPower);

        KeepCh = setdiff(1:size(EpochPower, 1), RemoveChannels);
        EpochPower    = EpochPower(KeepCh, :, :);
        PeriodicPower = PeriodicPower(KeepCh, :, :);
        Exponents     = Exponents(KeepCh, :);
        Offsets       = Offsets(KeepCh, :);
        RecChanlocs   = Chanlocs(KeepCh);

        if isempty(EpochPower) || isempty(PeriodicPower); continue; end

        if ~exist('PeriodicTopographies', 'var')
            nCh = numel(KeepCh);
            PeriodicTopographies  = nan(nPairs, 2, nCh, nStages, nBands);
            StandardTopographies  = nan(nPairs, 2, nCh, nStages, nBands);
            RefChanlocs = RecChanlocs;
        end

        %%% Peak detection (stage-averaged FOOOF)
        [PeriodicStagePower, FreqPeriodic] = oscip.compute.periodic_stage_power( ...
            EpochPower, Frequencies, Scoring, ScoringIndexes, MinEpochs, ...
            Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, ...
            Parameters.FOOOF.MeanSmoothSpan);

        if ~exist('Spectra', 'var')
            Spectra = nan(nPairs, 2, size(PeriodicStagePower, 3));
        end

        PeriodicPowerBands = squeeze(mean( ...
            oscip.average.power_bands(PeriodicStagePower, Bands, FreqPeriodic), 1, 'omitnan'));
        ExponentByStage = squeeze(oscip.average.stages( ...
            mean(Exponents, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
        OffsetByStage = squeeze(oscip.average.stages( ...
            mean(Offsets, 1, 'omitnan'), Scoring, ScoringIndexes, MinEpochs));
        PeaksByStageByBand = oscip.detect.peaks_by_band_by_stage(PeriodicStagePower, FreqPeriodic, Bands);

        %%% Fill metadata (needed before custom-band topography)
        MetadataStruct.(TwinField) = fill_table_rows(MetadataStruct.(TwinField), PairIdx, ...
            BandLabels, ScoringLabels, PeriodicPowerBands, ExponentByStage, OffsetByStage, PeaksByStageByBand);

        %%% Topography using each recording's custom peak-frequency bands
        CustomBands = oscip.utils.bandtable2struct( ...
            MetadataStruct.(TwinField)(PairIdx, :), Bands, ScoringLabels, []);
        PerioTopo = oscip.average.power_band_by_custom_stage( ...
            PeriodicPower, Scoring, ScoringIndexes, FrequenciesPeriodic, CustomBands, MinEpochs);
        PeriodicTopographies(PairIdx, TwinIdx, :, :, :) = PerioTopo;
        StandardTopographies(PairIdx, TwinIdx, :, :, :) = oscip.average.power_bands(PeriodicStagePower, Bands, FreqPeriodic);

        %%% Channel-averaged REM spectrum
        Spectra(PairIdx, TwinIdx, :) = squeeze(mean(PeriodicStagePower(:, REMStageIdx, :), 1, 'omitnan'));

        chART.sub_plot([], [1 2], [1 TwinIdx], [], true, '', PlotProps);

        oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==1, strcmp(BandLabels, 'Iota'))

    end
    chART.save_figure([TwinFile, '_REMpeak.png'], Source, PlotProps)
    disp(['Pair ', num2str(PairIdx), '/', num2str(nPairs)])
end

Chanlocs = RefChanlocs;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Save

Metadata = [MetadataStruct.Twin1; MetadataStruct.Twin2];
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);

writetable(Metadata, fullfile(Destination, 'TwinSpecparam.csv'))
save(fullfile(Destination, 'TwinSpecparam.mat'), ...
    'MetadataStruct', 'ScoringLabels', 'ScoringIndexes', 'BandLabels')

save(fullfile(Destination, 'TwinData.mat'), ...
    'MetadataStruct', 'PeriodicTopographies', 'StandardTopographies', ...
    'Bands', 'BandLabels', 'ScoringLabels', 'ScoringIndexes', ...
    'Spectra', 'FrequenciesPeriodic', 'Chanlocs')

disp('Done. Saved TwinSpecparam.csv/.mat and TwinData.mat')


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local functions

function Meta = fill_table_rows(Meta, PairIdx, BandLabels, ScoringLabels, ...
    PeriodicPowerBands, ExponentByStage, OffsetByStage, PeaksByStageByBand)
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
Table = oscip.utils.setup_blank_columns(Table, BandLabels, ScoringLabels, {'PeriodicPower', 'Peak'});
end

