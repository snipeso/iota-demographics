clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = true;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'Figure9'));
PlotProps = Parameters.PlotProps.Manuscript;
ProcessingLabel = Parameters.ProcessingLabel;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load data

MapFile = fullfile(Paths.Results, ['MapData_' ProcessingLabel '.mat']);
load(MapFile, 'MapData')
if isfield(MapData, 'SleepStage')
    SleepStage = MapData.SleepStage;
else
    SleepStage = 'R'; % Earlier saved maps were REM only.
end

if ~strcmp(MapData.ProcessingLabel, ProcessingLabel)
    error('Source maps and selected ICA branch do not match.')
end

% Honor anatomical exclusions even when plotting earlier saved results.
ExcludedParcels = contains(string(MapData.ParcelLabels(:)), ...
    Parameters.Source.ExcludedParcelLabels, 'IgnoreCase', true);
MapData.PeriodicPower(:, ExcludedParcels, :) = nan;
if isfield(MapData, 'PeriodicSpectra')
    MapData.PeriodicSpectra(:, ExcludedParcels, :) = nan;
end
MapData.ParcelIndex(ismember(MapData.ParcelIndex, find(ExcludedParcels))) = 0;
MapData.Geometry.ParcelIndex = MapData.ParcelIndex;

% Prep1 selects one recording per participant. Do not let repeated sessions
% receive extra weight if files were subsequently added by hand.
Participants = string(MapData.Metadata.Participant);
if numel(unique(Participants)) ~= numel(Participants)
    error('Source maps contain repeated participants. Rebuild the selected cohort.')
end

GroupPower = reshape(mean(MapData.PeriodicPower, 1, 'omitnan'), ...
    numel(MapData.ParcelLabels), numel(MapData.BandLabels));
ValidParticipants = reshape(sum(isfinite(MapData.PeriodicPower), 1), ...
    numel(MapData.ParcelLabels), numel(MapData.BandLabels));
MapData.GroupPower = GroupPower;
MapData.ValidRecordings = ValidParticipants;
MapData.Parameters.Source.ExcludedParcelLabels = Parameters.Source.ExcludedParcelLabels;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for BandIdx = 1:numel(MapData.BandLabels)

    BandLabel = MapData.BandLabels{BandIdx};
    FileLabel = ['Figure9_' BandLabel '_' ProcessingLabel];
    if ~Refresh && exist(fullfile(MainResultsFolder, [FileLabel '.fig']), 'file')
        continue
    end

    Parcel = string(MapData.ParcelLabels(:));
    CustomPeriodicPower = GroupPower(:, BandIdx);
    NParticipants = ValidParticipants(:, BandIdx);
    ParcelTable = table(Parcel, CustomPeriodicPower, NParticipants);
    ParcelTable = ParcelTable(~ExcludedParcels, :);

    % A missing scalp band or failed fit is missing, never zero. A valid fit
    % without a newly detected parcel peak remains part of the average.
    TopAreas = ParcelTable(isfinite(ParcelTable.CustomPeriodicPower), :);
    TopAreas = sortrows(TopAreas, 'CustomPeriodicPower', 'descend');
    TopAreas = TopAreas(1:min(Parameters.SourceMaps.TopAreas, height(TopAreas)), :);
    TopAreas.Rank = (1:height(TopAreas))';
    TopAreas = movevars(TopAreas, 'Rank', 'Before', 'Parcel');

    writetable(ParcelTable, fullfile(MainResultsFolder, [FileLabel '_AllAreas.csv']))
    writetable(TopAreas, fullfile(MainResultsFolder, ...
        [FileLabel '_Top' num2str(Parameters.SourceMaps.TopAreas) '.csv']))

    Figure = sourceloc_plot_maps(MapData.Geometry, MapData.ParcelIndex, ...
        CustomPeriodicPower, BandLabel, PlotProps, SleepStage);
    chART.save_figure([FileLabel '.tif'], MainResultsFolder, PlotProps)
    savefig(Figure, fullfile(MainResultsFolder, [FileLabel '.fig']))

end

save(fullfile(MainResultsFolder, ['GroupSourceMaps_' ProcessingLabel '.mat']), ...
    'GroupPower', 'ValidParticipants', 'MapData', 'Parameters', '-v7.3')

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Target-band spectra comparison

if ~isfield(MapData, 'PeriodicSpectra')
    error('Run Analysis2 again to include the parcel periodic spectra in MapData.')
end
TargetBand = MapData.TargetBand;
TargetBandIdx = find(strcmp(MapData.BandLabels, TargetBand));
if isempty(TargetBandIdx)
    error('The target band is missing from MapData. Run Analysis2 with Refresh=true.')
end
TargetBandPower = GroupPower(:, TargetBandIdx);
ValidParcelIndexes = find(isfinite(TargetBandPower));
if isempty(ValidParcelIndexes)
    warning('SourceLoc:MissingTargetBand', ...
        'No valid target-band power available for the parcel spectra comparison.')
else
    [~, HighestPowerIdx] = max(TargetBandPower(ValidParcelIndexes));
    [~, LowestPowerIdx] = min(TargetBandPower(ValidParcelIndexes));
    HighestParcelIndex = ValidParcelIndexes(HighestPowerIdx);
    LowestParcelIndex = ValidParcelIndexes(LowestPowerIdx);
    FrequenciesPeriodic = MapData.FrequenciesPeriodic;
    GroupPeriodicSpectra = reshape(mean(MapData.PeriodicSpectra, 1, 'omitnan'), ...
        numel(MapData.ParcelLabels), numel(FrequenciesPeriodic));
    MeanParcelSpectrum = mean(GroupPeriodicSpectra, 1, 'omitnan');
    ComparisonSpectra = [GroupPeriodicSpectra(HighestParcelIndex, :); ...
        MeanParcelSpectrum; GroupPeriodicSpectra(LowestParcelIndex, :)];
    ComparisonLabels = {['Highest: ' MapData.ParcelLabels{HighestParcelIndex}], ...
        'Mean across parcels', ['Lowest: ' MapData.ParcelLabels{LowestParcelIndex}]};

    Figure = figure;
    Layout = tiledlayout(1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    SpectrumAxes = gobjects(1, 3);
    for SpectrumIdx = 1:3
        SpectrumAxes(SpectrumIdx) = nexttile(Layout);
        plot(FrequenciesPeriodic, ComparisonSpectra(SpectrumIdx, :), 'LineWidth', 1.5)
        yline(0, ':')
        xlabel('Frequency (Hz)')
        ylabel('Periodic power (pp)')
        title(ComparisonLabels{SpectrumIdx}, 'Interpreter', 'none')
        xlim([min(FrequenciesPeriodic) max(FrequenciesPeriodic)])
        box off
    end
    linkaxes(SpectrumAxes, 'xy')
    title(Layout, [SleepStage ' | parcels ranked by mean ' TargetBand ' band periodic power'], ...
        'Interpreter', 'none')
    FileLabel = ['Figure9_' TargetBand '_ParcelSpectra_' ProcessingLabel];
    chART.save_figure([FileLabel '.tif'], MainResultsFolder, PlotProps)
    savefig(Figure, fullfile(MainResultsFolder, [FileLabel '.fig']))
    save(fullfile(MainResultsFolder, [FileLabel '.mat']), ...
        'FrequenciesPeriodic', 'GroupPeriodicSpectra', 'MeanParcelSpectrum', ...
        'HighestParcelIndex', 'LowestParcelIndex', 'ComparisonSpectra', ...
        'ComparisonLabels', 'TargetBandPower', 'TargetBand', 'SleepStage', 'Parameters')
end
