% Within-subject spectral consistency across longitudinal sessions.
% For each longitudinal participant, loads periodic power spectra per sleep
% stage across all sessions, stores them in a matrix, and saves a figure
% with all sessions overlaid by stage.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters = analysisParameters();
Paths = Parameters.Paths;
CacheDir = Paths.Cache;
ScoringIndexes = Parameters.Labels.ScoringIndexes;
ScoringLabels = Parameters.Labels.ScoringLabels;
nStages = numel(ScoringIndexes);
MaxSessions = 5;
nFreqs = 173;

PlotProps = Parameters.PlotProps.Manuscript;

Results = check_folder(fullfile(CacheDir, 'SpectraCheck'));

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare metadata

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata', 'AllPeriodicSpectra', 'FrequenciesPeriodic')
MetadataFull = Metadata; % keep original row-indexing to look up AllPeriodicSpectra

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata, true, 'Sessions');

IotaParticipants = unique(Metadata.Participant(Metadata.Session==1 & Metadata.R_PeakAmplitude_Iota > Parameters.AmplitudeThreshold));

Metadata = Metadata(ismember(Metadata.Participant, IotaParticipants), :);
[MetadataLongi, LongiParticipants] = select_longitudinal_data(Metadata);
nParticipants = numel(LongiParticipants);

StageColors = oscip.plot.get_stage_colors(ScoringIndexes);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Fill matrix from pre-computed spectra
% SpectraAll: nParticipants x MaxSessions x nStages x nFreqs

SpectraAll = nan(nParticipants, MaxSessions, nStages, nFreqs);

for ParticipantIdx = 1:nParticipants
    ParticipantId = LongiParticipants{ParticipantIdx};
    ParticipantRows = MetadataLongi(strcmp(MetadataLongi.Participant, ParticipantId), :);

    for SessionIdx = 1:MaxSessions
        Row = ParticipantRows(ParticipantRows.Session == SessionIdx, :);
        if isempty(Row); continue; end

        ParticipantOrig = Row.ParticipantOriginal{1};
        SessionOrig = Row.SessionOriginal;
        Dataset = Row.Dataset{1};

        RowMask = strcmp(MetadataFull.Dataset, Dataset) & strcmp(MetadataFull.Participant, ParticipantOrig) & MetadataFull.Session==SessionOrig;
        if ~any(RowMask); continue; end
        RecIdx = MetadataFull.RecordingIndex(RowMask);

        % Average across channels: nStages x nFreqs
        ChanAvg = squeeze(mean(AllPeriodicSpectra(RecIdx, :, :, :), 2, 'omitnan'));

        SpectraAll(ParticipantIdx, SessionIdx, :, :) = ChanAvg;
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Plot: 1 x nStages figure per participant, all sessions overlaid

close all
Prcnt = [.4 .6 .8 1, 1.2];

for ParticipantIdx = 1:nParticipants
    ParticipantId = LongiParticipants{ParticipantIdx};
    ParticipantRows = MetadataLongi(strcmp(MetadataLongi.Participant, ParticipantId), :);
    Dataset = ParticipantRows.Dataset{1};
    OutputFolder = fullfile(Paths.SourcePower, Dataset);

    figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 8])
    Grid = [1, nStages];

    for StageIdx = 1:nStages
        chART.sub_plot([], Grid, [1, StageIdx], [], true, '', PlotProps);
        hold on

        BaseColor = StageColors(StageIdx, :);


        for SessionIdx = 1:MaxSessions

            SessionColor = chART.utils.pale_colors(BaseColor, Prcnt(SessionIdx));

            Spectra = squeeze(SpectraAll(ParticipantIdx, SessionIdx, StageIdx, :));
            if all(isnan(Spectra)); continue; end

            Weight = SessionIdx / MaxSessions;

            plot(FrequenciesPeriodic, Spectra, 'Color', SessionColor, 'LineWidth', PlotProps.Line.Width, 'DisplayName', num2str(SessionIdx));
        end

        chART.set_axis_properties(PlotProps)
        xlabel('Frequency (Hz)')
        if StageIdx == 1; ylabel('Periodic power (pp)'); end
        title(ScoringLabels{StageIdx})
        xlim(Parameters.FOOOF.FrequencyRange)

        if StageIdx == nStages
            legend
            set(legend, 'itemtokensize', [10 10])
        end
    end

    title(ParticipantId)
    chART.save_figure(['AllSessionSpectra_', ParticipantId, '.png'], Results, PlotProps)
end


%%

MetadataLongi.R_PeakAmplitude_Iota = mat2gray(MetadataLongi.R_PeakAmplitude_Iota, [10 50]);

figure('Units','centimeters','Position',[0 0 20 10])
hold on
for ParticipantIdx = 1:numel(LongiParticipants)
    Indexes = ismember(MetadataLongi.Participant, LongiParticipants{ParticipantIdx});
    Line = plot(MetadataLongi.Age(Indexes), MetadataLongi.R_PeakFrequency_Iota(Indexes));
    scatter(MetadataLongi.Age(Indexes), MetadataLongi.R_PeakFrequency_Iota(Indexes), MetadataLongi.R_PeakAmplitude_Iota(Indexes), 'filled', 'MarkerFaceAlpha', .5, 'MarkerFaceColor', Line.Color)
end