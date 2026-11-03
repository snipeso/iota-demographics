% Age effects on REM sleep iota

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
Stats = Parameters.Stats;
Bands = Parameters.Bands;
BandLabels = fieldnames(Bands);
AmplitudeThreshold = Parameters.AmplitudeThreshold;
SplitBandwidthValue = Parameters.SplitBandwidthValue;
StatsResultsFolder = check_folder(fullfile(Paths.Results, 'Stats'));

% Optional output-folder override.
if exist('ResultsTextOutputFolder', 'var')
    StatsResultsFolder = check_folder(ResultsTextOutputFolder);
else
    ResultsTextOutputFolder = StatsResultsFolder;
end
ResultsText = {};
Heading = 'Age effects on REM sleep iota';
section_header(Heading)

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'ScoringLabels')
[Metadata, MetadataUnique, MetadataNight1, MetadataNight2] = adjust_metadata(Metadata, 'Sessions');
EnoughWake = ~isnan(MetadataUnique.W_Power_Theta);
EnoughREM = ~isnan(MetadataUnique.R_Power_Theta);

SigmoidData = load(fullfile(CacheDir, 'Transitions.mat'), 'SigmoidsIntoREM', 'SigmoidsOutofREM', 'MetadataUnique');


%% Narrowband and broadband proportions by age
disp(' ')
disp('____basic peak properties_____')

BandwidthLimit = Parameters.SplitBandwidthValue;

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
    fprintf('\nProportion narrowband (BW < %.1f Hz) by age group, %s:\n', ...
        BandwidthLimit, PeakSets{SetIdx, 1});
    for GroupIdx = 1:numel(AgeGroupLabels)
        InGroup = InSet & AgeGroup == GroupIdx;
        nNarrow = nnz(InGroup & IsNarrow);
        nTotal = nnz(InGroup);
        fprintf('  %s: narrow = %s / %s (%s)\n', AgeGroupLabels{GroupIdx}, ...
            n_string(nNarrow), n_string(nTotal), pct_string(nNarrow / max(nTotal, 1)));
        % Text for the paper
        ResultsText(end+1, :) = {Heading, 'Narrowband proportions by age and amplitude', ...
            sprintf('%s: %s (%s/%s) had narrow iota peaks (bandwidth < %s Hz; %s).', ...
            AgeGroupLabels{GroupIdx}, pct_string(nNarrow/nTotal), n_string(nNarrow), n_string(nTotal), ...
            num_string(BandwidthLimit, 1), PeakSets{SetIdx, 1})};
    end

end


%%% Pearson correlations Age x {Frequency, Amplitude, Bandwidth} for iota
AgeMeasures = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
AgeMeasureLabels = {'Frequency', 'Amplitude', 'Bandwidth'};

LargeAmpMask = MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

for MeasureIdx = 1:numel(AgeMeasures)
    Col = AgeMeasures{MeasureIdx};
    Vals = MetadataUnique.(Col);

    ValidLarge = isfinite(Vals) & isfinite(MetadataUnique.Age) & LargeAmpMask;
    [rLarge, pLarge] = corr(MetadataUnique.Age(ValidLarge), Vals(ValidLarge));

    ValidSmall = isfinite(Vals) & isfinite(MetadataUnique.Age) & ~LargeAmpMask;
    if nnz(ValidSmall) > 3
        [rSmall, pSmall] = corr(MetadataUnique.Age(ValidSmall), Vals(ValidSmall));
        FragSmall = corr_fragment(rSmall, pSmall, nnz(ValidSmall));
    else
        FragSmall = '(too few small-amp peaks)';
    end

    fprintf('Age x iota %s:\n', AgeMeasureLabels{MeasureIdx});
    fprintf('  Peaks >= %.1f pp: %s\n', AmplitudeThreshold, corr_fragment(rLarge, pLarge, nnz(ValidLarge)));
    fprintf('  Peaks <  %.1f pp: %s\n', AmplitudeThreshold, FragSmall);
    % Text for the paper
    ResultsText(end+1, :) = {Heading, 'Age correlations of iota peak properties', ...
        sprintf('Age and peak %s: peaks >=%s pp, %s; peaks <%s pp, %s.', ...
        lower(AgeMeasureLabels{MeasureIdx}), num_string(AmplitudeThreshold, 1), corr_fragment(rLarge, pLarge, nnz(ValidLarge)), ...
        num_string(AmplitudeThreshold, 1), FragSmall)};
end


BetaIdx = find(strcmp(BandLabels, 'Beta'), 1);
IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
SigMidpointCol = 3;
PairAboveThreshold = ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Beta >= AmplitudeThreshold & ...
    SigmoidData.MetadataUnique.R_PeakAmplitude_Iota >= AmplitudeThreshold;

%%% Beta vs iota sigmoid midpoint difference shrinks with age (Fig 5G)
MidpointDiffInto = SigmoidData.SigmoidsIntoREM(:, IotaIdx, SigMidpointCol) - ...
    SigmoidData.SigmoidsIntoREM(:, BetaIdx, SigMidpointCol);
Valid = PairAboveThreshold & isfinite(MidpointDiffInto) & ...
    isfinite(SigmoidData.MetadataUnique.Age);
[rMidpointDiff, p] = corr(MidpointDiffInto(Valid), SigmoidData.MetadataUnique.Age(Valid));
fprintf('\nIota-minus-beta sigmoid midpoint diff (into REM) vs age:\n');
fprintf('  %s\n', corr_fragment(rMidpointDiff, p, nnz(Valid)));


% Text for the paper
ResultsText(end+1, :) = {Heading, 'Age and beta-iota transition timing difference', sprintf('The iota-minus-beta transition midpoint difference into REM correlated with age: %s.', corr_fragment(rMidpointDiff, p, nnz(Valid)))};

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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Text for the paper

ReportText = display_paper_text(Heading, ResultsText);
File = fopen(fullfile(StatsResultsFolder, 'Results4_AgeEffects_output.txt'), 'w', 'n', 'UTF-8');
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
