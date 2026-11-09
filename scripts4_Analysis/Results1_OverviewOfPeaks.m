% Channel-average iota peak classification by sleep stage (Suppl. Fig. 1.2D).
% Loads AverageStagePeaks.mat from Analysis2_DetectAveragePeaks and uses the
% recording with the most REM sleep per participant, as in Figure 1.
% The dominant iota peak is a potential harmonic if it is within 2 Hz of
% twice or three times the dominant lower-frequency peak and that peak is
% at least as large. Each stage uses all selected participants as its
% denominator. Missing stage spectra count as no detected peak.
% Prints counts and percentages and saves text, CSV and MAT results in Results/Stats.


%% Channel-average iota peaks by sleep stage

% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
if exist('ResultsTextOutputFolder', 'var')
    StatsResultsFolder = check_folder(ResultsTextOutputFolder);
else
    StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));
end

% Match the tolerance in Figure1_OverviewOfPeaks, Suppl. Fig. 1.2D.
HarmonicRange = 2;
Heading = 'Channel-average iota peaks by sleep stage';


% Load the same participant sample as Figure 1

load(fullfile(CacheDir, 'AverageStagePeaks.mat'), 'MatchHarmonics', 'ScoringLabels')
[MatchHarmonics, UniqueMatched] = adjust_metadata(MatchHarmonics);
nParticipants = height(UniqueMatched);
ResultsText = cell(0, 3);
PeakClassification = table();


% Potential harmonic, non-harmonic and no peak

% One selected recording per participant, chosen by maximum TimeREM.
% As in panel D, all selected participants remain in each stage's denominator.
% Missing stage spectra and absent iota peaks both count as no detected peak.
for ScoringIdx = numel(ScoringLabels):-1:1
    Stage = ScoringLabels{ScoringIdx};
    Frequencies1 = UniqueMatched.([Stage, '_Frequency_Iota']);
    FrequenciesLower = UniqueMatched.([Stage, '_Frequency_Lower']);
    Amplitudes1 = UniqueMatched.([Stage, '_Amplitude_Iota']);
    AmplitudesLower = UniqueMatched.([Stage, '_Amplitude_Lower']);

    HasPeak = ~isnan(Amplitudes1);
    IsHarmonic = HasPeak & ...
        (abs(FrequenciesLower*2 - Frequencies1) <= HarmonicRange | ...
        abs(FrequenciesLower*3 - Frequencies1) <= HarmonicRange) & ...
        AmplitudesLower >= Amplitudes1;

    nHarmonic = nnz(IsHarmonic);
    nNonHarmonic = nnz(HasPeak & ~IsHarmonic);
    nNoPeak = nnz(~HasPeak);
    PercentHarmonic = 100*nHarmonic/nParticipants;
    PercentNonHarmonic = 100*nNonHarmonic/nParticipants;
    PercentNoPeak = 100*nNoPeak/nParticipants;

    PeakClassification = [PeakClassification; table({Stage}, nParticipants, ...
        nHarmonic, PercentHarmonic, nNonHarmonic, PercentNonHarmonic, ...
        nNoPeak, PercentNoPeak, 'VariableNames', {'Stage', 'NParticipants', ...
        'NHarmonic', 'PercentHarmonic', 'NNonHarmonic', 'PercentNonHarmonic', ...
        'NNoPeak', 'PercentNoPeak'})];

    ResultsText(end+1, :) = {Heading, Stage, sprintf( ...
        '%s: potential harmonics %d/%d (%.1f%%), non-harmonic %d/%d (%.1f%%), no peak %d/%d (%.1f%%).', ...
        Stage, nHarmonic, nParticipants, PercentHarmonic, ...
        nNonHarmonic, nParticipants, PercentNonHarmonic, ...
        nNoPeak, nParticipants, PercentNoPeak)};
end


% Print and save the report

ReportText = sprintf('%s\nOne selected recording per participant (maximum TimeREM).\nPotential harmonic: within %g Hz of 2x or 3x a lower-frequency peak with equal or greater amplitude.\nDenominator: all selected participants in every stage; no peak includes missing stage spectra.\n\n%s\n', ...
    Heading, HarmonicRange, strjoin(ResultsText(:, 3), newline));
fprintf('%s', ReportText);
File = fopen(fullfile(StatsResultsFolder, 'Results1_OverviewOfPeaks_output.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s', ReportText);
fclose(File);
writetable(PeakClassification, fullfile(StatsResultsFolder, 'Results1_OverviewOfPeaks_counts.csv'));
save(fullfile(StatsResultsFolder, 'Results1_OverviewOfPeaks_results.mat'), ...
    'ResultsText', 'PeakClassification', 'HarmonicRange', 'Parameters');
