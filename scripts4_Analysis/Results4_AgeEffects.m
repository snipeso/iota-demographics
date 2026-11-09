% Age effects on REM sleep iota

%% Parameters and shared metadata

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
AmplitudeThreshold = Parameters.AmplitudeThreshold;
BandwidthLimit = Parameters.SplitBandwidthValue;
StatsResultsFolder = check_folder(Paths.Stats);
Heading = 'Age effects on REM sleep iota';

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique] = adjust_metadata(Metadata);


%% Age effects on REM sleep iota

ResultsText = {};
section_header(Heading)


% Proportions for all detected peaks and for peaks >=0.3 pp.
% Boundaries explicitly requested by the author.
AgeGroupLabels = {'<20 y', '20-30 y (inclusive)', '>30 y'};
AgeGroup = nan(height(MetadataUnique), 1);
AgeGroup(MetadataUnique.Age < 20) = 1;
AgeGroup(MetadataUnique.Age >= 20 & MetadataUnique.Age <= 30) = 2;
AgeGroup(MetadataUnique.Age > 30) = 3;

HasPeak = ~isnan(MetadataUnique.R_PeakBandwidth_Iota);
IsNarrow = MetadataUnique.R_PeakBandwidth_Iota < BandwidthLimit;
AboveThreshold = MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

PeakSets = {'all detected peaks', HasPeak; ...
    sprintf('peaks >= %.1f pp', AmplitudeThreshold), HasPeak & AboveThreshold};

for SetIdx = 1:size(PeakSets, 1)
    InSet = PeakSets{SetIdx, 2} & ~isnan(AgeGroup);
    for GroupIdx = 1:numel(AgeGroupLabels)
        InGroup = InSet & AgeGroup == GroupIdx;
        nNarrow = nnz(InGroup & IsNarrow);
        nTotal = nnz(InGroup);
        ResultsText(end+1, :) = {Heading, [AgeGroupLabels{GroupIdx}, ', ', PeakSets{SetIdx, 1}, ': narrowband proportion'], ...
            sprintf('%s (%s/%s)', pct_string(nNarrow/nTotal), n_string(nNarrow), n_string(nTotal))};
    end

end


% Descriptive prevalence counts for the paper.
for AgeLabel = {'children under 12', 'adults over 55'}
    if strcmp(AgeLabel{1}, 'children under 12'); InAgeGroup = MetadataUnique.Age < 12;
    else; InAgeGroup = MetadataUnique.Age > 55; end
    InAgeGroup = InAgeGroup & ~isnan(MetadataUnique.R_Power_Theta);
    ResultsText(end+1, :) = {Heading, 'Peak prevalence by age', ...
        sprintf('An iota peak was detected in %s of %s (%s/%s participants).', ...
        pct_string(nnz(InAgeGroup & ~isnan(MetadataUnique.R_PeakFrequency_Iota))/nnz(InAgeGroup)), ...
        AgeLabel{1}, n_string(nnz(InAgeGroup & ~isnan(MetadataUnique.R_PeakFrequency_Iota))), n_string(nnz(InAgeGroup)))};
end

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_AgeEffects.txt'), 'w', 'n', 'UTF-8');
fprintf(File, '%s\n', ReportText);
fclose(File);
save(fullfile(StatsResultsFolder, 'Results4_AgeEffects_results.mat'), ...
    'ResultsText', 'Parameters');

function ReportText = display_paper_text(Heading, ResultsText)
Parts = {};
PreviousSubheading = '';
for LineIdx = 1:size(ResultsText, 1)
    if ~strcmp(ResultsText{LineIdx, 2}, PreviousSubheading)
        Parts{end+1} = sprintf('\n--- %s ---\n', ResultsText{LineIdx, 2});
        PreviousSubheading = ResultsText{LineIdx, 2};
    end
    Parts{end+1} = ResultsText{LineIdx, 3};
end
ReportText = sprintf('%s\n%s', Heading, strjoin(Parts, newline));
section_header(Heading)
fprintf('%s\n', ReportText);
end
