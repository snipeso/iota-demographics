% Assembles twin REM spectra and iota topographies; runs Falconer's ACE stats.
% Inputs:  TwinSpecparam.csv; Specparam .mat files (one per recording)
% Outputs: TwinData.mat (spectra, topographies, metadata, pair structure)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters     = twinParameters();
Paths          = Parameters.Paths;
Source         = Paths.results;
SourcePower    = Paths.specparam;
RemoveChannels = Parameters.Channels.Remove;
Bands          = Parameters.Bands;
REMStage       = 1;   % Scoring == 1 is REM

Metadata = readtable(fullfile(Source, 'TwinSpecparam.csv'));
Metadata.HasIota = ~isnan(Metadata.R_PeakFrequency_Iota);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Setup twin pairs

MZ1 = Metadata(Metadata.Zygosity == 1 & Metadata.TwinID == 1, :);
MZ2 = Metadata(ismember(Metadata.PairedCode, MZ1.PairedCode) & Metadata.TwinID == 2, :);

DZ1 = Metadata(Metadata.Zygosity == 2 & Metadata.TwinID == 1, :);
DZ2 = Metadata(ismember(Metadata.PairedCode, DZ1.PairedCode) & Metadata.TwinID == 2, :);

PairCodes = [unique(MZ1.PairedCode); unique(DZ1.PairedCode)];
PairCodes(PairCodes == 25) = [];   % triplet handled separately under pair 24
nMZ = numel(unique(MZ1.PairedCode));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load spectra and topographies

nRecordings     = size(Metadata, 1);
SpectraAll      = cell(nRecordings, 1);
TopoAll         = cell(nRecordings, 1);
FrequenciesPeriodic = [];
RefChanlocs         = [];

for RecIdx = 1:nRecordings
    Filepath = fullfile(SourcePower, [Metadata.File{RecIdx}, '.mat']);
    if ~exist(Filepath, 'file')
        warning('Missing file: %s', Metadata.File{RecIdx})
        continue
    end

    load(Filepath, 'PeriodicPower', 'FrequenciesPeriodic', 'Artefacts', 'Scoring', 'Chanlocs')

    Power   = sprep.remove_artefacts(PeriodicPower, Artefacts);
    KeepCh  = setdiff(1:size(Power, 1), RemoveChannels);
    Power   = Power(KeepCh, :, :);
    RecChanlocs = Chanlocs(KeepCh);

    REMEpochs = Scoring == REMStage;
    if ~any(REMEpochs); continue; end

    SpectraAll{RecIdx} = squeeze(mean(mean(Power(:, REMEpochs, :), 2, 'omitnan'), 1, 'omitnan'));

    IotaIdx        = FrequenciesPeriodic >= Bands.Iota(1) & FrequenciesPeriodic <= Bands.Iota(2);
    TopoAll{RecIdx} = squeeze(mean(mean(Power(:, REMEpochs, IotaIdx), 2, 'omitnan'), 3, 'omitnan'));

    if isempty(RefChanlocs)
        RefChanlocs = RecChanlocs;
    end

    disp(['Loaded ', num2str(RecIdx), '/', num2str(nRecordings), ': ', Metadata.File{RecIdx}])
end

Chanlocs = RefChanlocs;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Save

save(fullfile(Source, 'TwinData.mat'), ...
    'Metadata', 'MZ1', 'MZ2', 'DZ1', 'DZ2', 'PairCodes', 'nMZ', ...
    'SpectraAll', 'TopoAll', 'FrequenciesPeriodic', 'Chanlocs')

disp('Done. Saved TwinData.mat')
