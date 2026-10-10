% Calculate source Welch spectra separately for each clean REM epoch.
% Windows never span cuts between the original scoring epochs.

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = false;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
Files = dir(fullfile(Paths.SourceReconstruction, ['*_', Parameters.ProcessingLabel, '.mat']));
if ~exist(Paths.SourcePower, 'dir')
    mkdir(Paths.SourcePower)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for RecordingIdx = 1:numel(Files)

    PowerFile = fullfile(Paths.SourcePower, Files(RecordingIdx).name);
    if exist(PowerFile, 'file') && ~Refresh
        disp(['Already did ', Files(RecordingIdx).name])
        continue
    end
    load(fullfile(Files(RecordingIdx).folder, Files(RecordingIdx).name), 'Source')
    assert(strcmp(Source.Parameters.ProcessingLabel, Parameters.ProcessingLabel), 'Processing branches differ.')
    clear ICAEEG
    load(Source.CleanFile, 'ICAEEG', 'OriginalEpochs')
    assert(exist('ICAEEG', 'var') == 1, 'Regenerate this clean file with Prep1 Refresh=true to save ICAEEG.')
    assert(size(Source.Filters, 2)==size(ICAEEG.data, 1), 'Source filters and EEG channels differ.')
    assert(isequal(Source.ChannelLabels(:), {ICAEEG.chanlocs.labels}'), ...
        'Source filters and EEG channel order differ.')
    assert(all(isfinite(ICAEEG.data(:))), 'Clean REM contains missing samples; do not concatenate them for Welch.')

    nEpochs = size(ICAEEG.data, 3);
    nSources = size(Source.Filters, 1);
    [Frequencies, nFrequencies] = oscip.utils.expected_frequencies(Parameters.Welch.WindowLength, ICAEEG.srate, false);
    EpochPower = nan(nSources, nEpochs, nFrequencies, 'single');
    ValidSources = all(isfinite(Source.Filters), 2) & any(Source.Filters~=0, 2);
    assert(any(ValidSources), 'No valid source filters.')

    for EpochIdx = 1:nEpochs
        SourceData = double(Source.Filters(ValidSources, :))*double(ICAEEG.data(:, :, EpochIdx));
        [Power, Frequencies] = oscip.compute_power(SourceData, ICAEEG.srate, ...
            Parameters.Welch.WindowLength, Parameters.Welch.Overlap, false);
        EpochPower(ValidSources, EpochIdx, :) = reshape(single(Power), nnz(ValidSources), 1, []);
    end

    SourcePower = struct();
    SourcePower.EpochPower = EpochPower;
    SourcePower.ValidSources = ValidSources;
    SourcePower.Frequencies = Frequencies;
    SourcePower.OriginalEpochs = OriginalEpochs;
    SourcePower.Metadata = Source.Metadata;
    SourcePower.CustomBands = Source.CustomBands;
    SourcePower.ParcelIndex = Source.ParcelIndex;
    SourcePower.ParcelLabels = Source.ParcelLabels;
    SourcePower.Geometry = Source.Geometry;
    SourcePower.Parameters = Source.Parameters;
    SourcePower.Welch = Parameters.Welch;
    SourcePower.CleanMinutes = nEpochs*size(ICAEEG.data, 2)/ICAEEG.srate/60;
    save(PowerFile, 'SourcePower', '-v7.3')
    disp(['Finished ', Files(RecordingIdx).name])
end
