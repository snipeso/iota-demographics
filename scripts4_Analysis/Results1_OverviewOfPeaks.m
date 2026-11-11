% Channel-average iota peak classification by sleep stage (Suppl. Fig. 1.2D).
% Loads AverageStagePeaks.mat from Analysis2_DetectAveragePeaks and uses the
% recording with the most REM sleep per participant, as in Figure 1.
% Pools panel D's amplitude classes across age bins, using only recordings
% with a theta-power estimate in the respective stage.
% Prints the report and saves it alongside the classification counts.


%% Parameters and shared metadata

Parameters = analysisParameters();
Paths = Parameters.Paths;
StatsResultsFolder = check_folder(Paths.Stats);

Heading = 'Channel-average iota peaks by sleep stage';


% Load the same participant sample as Figure 1

load(fullfile(Paths.Cache, 'AverageStagePeaks.mat'), 'MatchHarmonics', 'ScoringLabels')
BandCache = load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'), 'Metadata');
[~, UniqueMatched, HasStageData] = iota_stage_sample(MatchHarmonics, BandCache.Metadata, ScoringLabels);


%% Channel-average iota peaks by sleep stage

ResultsText = cell(0, 3);
PeakClassification = table();
StagePeakCounts = strings(numel(ScoringLabels), 1);


for ScoringIdx = numel(ScoringLabels):-1:1
    Stage = ScoringLabels{ScoringIdx};
    StageSample = UniqueMatched(HasStageData(:, ScoringIdx), :);
    [IotaClass, ClassLabels, AgeBins] = iota_peak_age_classes(StageSample, Stage);
    PlottedRows = ~isnan(discretize(StageSample.Age, AgeBins)) & ~isnan(IotaClass);
    ClassCounts = sum(IotaClass(PlottedRows) == (1:numel(ClassLabels)), 1);
    nParticipants = sum(ClassCounts);
    PinkClasses = 3:numel(ClassLabels);
    nHarmonic = ClassCounts(1);
    nNoPeak = ClassCounts(2);
    nNonHarmonic = sum(ClassCounts(PinkClasses));
    StagePeakCounts(ScoringIdx) = sprintf('%s: %d/%d', Stage, nNonHarmonic, nParticipants);
    PinkBinText = arrayfun(@(Bin) sprintf('%s: %d/%d (%.1f%%)', ClassLabels{Bin}, ...
        ClassCounts(Bin), nParticipants, 100*ClassCounts(Bin)/nParticipants), PinkClasses, 'UniformOutput', false);
    PercentHarmonic = 100*nHarmonic/nParticipants;
    PercentNonHarmonic = 100*nNonHarmonic/nParticipants;
    PercentNoPeak = 100*nNoPeak/nParticipants;

    PeakClassification = [PeakClassification; table({Stage}, nParticipants, ...
        nHarmonic, PercentHarmonic, nNonHarmonic, PercentNonHarmonic, ...
        nNoPeak, PercentNoPeak, 'VariableNames', {'Stage', 'NParticipants', ...
        'NHarmonic', 'PercentHarmonic', 'NNonHarmonic', 'PercentNonHarmonic', ...
        'NNoPeak', 'PercentNoPeak'})];

    ResultsText(end+1, :) = {Heading, Stage, sprintf( ...
        ['%s: potential harmonics %d/%d (%.1f%%),\nnon-harmonic %d/%d (%.1f%%),\nno peak %d/%d (%.1f%%).\n' ...
        'Pink amplitude bins: %s.'], ...
        Stage, nHarmonic, nParticipants, PercentHarmonic, ...
        nNonHarmonic, nParticipants, PercentNonHarmonic, ...
        nNoPeak, nParticipants, PercentNoPeak, strjoin(PinkBinText, '; '))};
end


writetable(PeakClassification, fullfile(StatsResultsFolder, 'Results1_OverviewOfPeaks_counts.csv'));
PeakCountText = sprintf('Iota peaks in the pink categories of Suppl. Figure 1.2D among participants with usable stage data (%s).', ...
    strjoin(StagePeakCounts, '; '));
ReportText = strjoin([string(Heading); string(PeakCountText); string(ResultsText(:, 3))], sprintf('\n\n'));
fprintf('%s\n', ReportText);
writelines(ReportText, fullfile(StatsResultsFolder, 'Results1_OverviewOfPeaks.txt'), 'Encoding', 'UTF-8');
