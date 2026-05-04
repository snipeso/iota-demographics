clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;

MainResultsFolder = check_folder(fullfile(Paths.Results, 'MainFigures'));
SupplResultsFolder = check_folder(fullfile(Paths.Results, 'SupplFigures'));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare data

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata, true, 'Sessions');


% Gather participants with longitudinal data
LongiParticipants = unique(Metadata.Participant(Metadata.Session>2));

MetadataLongi = Metadata(ismember(Metadata.Participant, LongiParticipants), :);


%%

MetadataLongi.R_PeakAmplitude_Iota = mat2gray(MetadataLongi.R_PeakAmplitude_Iota, [10 50]);

figure('Units','centimeters','Position',[0 0 20 10])
hold on
for ParticipantIdx = 1:numel(LongiParticipants)
    Indexes = ismember(MetadataLongi.Participant, LongiParticipants{ParticipantIdx});
    Line = plot(MetadataLongi.Age(Indexes), MetadataLongi.R_PeakFrequency_Iota(Indexes));
    scatter(MetadataLongi.Age(Indexes), MetadataLongi.R_PeakFrequency_Iota(Indexes), MetadataLongi.R_PeakAmplitude_Iota(Indexes), 'filled', 'MarkerFaceAlpha', .5, 'MarkerFaceColor', Line.Color)
end



