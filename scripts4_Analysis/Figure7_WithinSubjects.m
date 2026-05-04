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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load and prepare metadata

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata, true, 'Sessions');

LongiParticipants = unique(Metadata.Participant(Metadata.Session > 2));
nParticipants = numel(LongiParticipants);
MetadataLongi = Metadata(ismember(Metadata.Participant, LongiParticipants), :);

StageColors = oscip.plot.get_stage_colors(ScoringIndexes);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load spectral data, clean, and fill matrix
% SpectraAll: nParticipants x MaxSessions x nStages x nFreqs

SpectraAll = nan(nParticipants, MaxSessions, nStages, nFreqs);
FrequenciesPeriodic = [];

for ParticipantIdx = 1:nParticipants
    ParticipantId = LongiParticipants{ParticipantIdx};
    ParticipantRows = MetadataLongi(strcmp(MetadataLongi.Participant, ParticipantId), :);

    for SessionNum = 1:MaxSessions
        Row = ParticipantRows(ParticipantRows.Session == SessionNum, :);
        if isempty(Row); continue; end

        ParticipantOrig = Row.ParticipantOriginal{1};
        SessionOrig = Row.SessionOriginal;
        Dataset = Row.Dataset{1};

        Filename = [ParticipantOrig, '_', Dataset, '_Session', num2str(SessionOrig), '.mat'];
        Filepath = fullfile(Paths.SourcePower, Dataset, Filename);

        if ~exist(Filepath, 'file')
            warning('File not found: %s', Filepath)
            continue
        end

        Data = load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Frequencies', 'Artefacts', 'Chanlocs');

        EpochPower = sprep.remove_artefacts(Data.EpochPower, Data.Artefacts);
        EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
        KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Data.Chanlocs);
        EpochPower = EpochPower(KeepChannels, :, :);

        [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power( ...
            EpochPower, Data.Frequencies, Data.Scoring, Data.ScoringIndexes, 10, ...
            Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

        % Average across channels: nFileStages x nFreqs
        ChanAvg = squeeze(mean(PeriodicStagePower, 1, 'omitnan'));

        % Map file stage order to reference stage order
        for StageIdx = 1:nStages
            FileStageIdx = find(Data.ScoringIndexes == ScoringIndexes(StageIdx));
            if ~isempty(FileStageIdx)
                SpectraAll(ParticipantIdx, SessionNum, StageIdx, :) = ChanAvg(FileStageIdx, :);
            end
        end
    end
end

if isempty(FrequenciesPeriodic)
    warning('No spectral data loaded. Nothing to plot.')
    return
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Plot: 1 x nStages figure per participant, all sessions overlaid

for ParticipantIdx = 1:nParticipants
    ParticipantId = LongiParticipants{ParticipantIdx};
    ParticipantRows = MetadataLongi(strcmp(MetadataLongi.Participant, ParticipantId), :);
    Dataset = ParticipantRows.Dataset{1};
    OutputFolder = fullfile(Paths.SourcePower, Dataset);

    figure('Units', 'centimeters', 'Position', [0 0 PlotProps.Figure.Width 8])
    Grid = [1, nStages];

    for StageIdx = 1:nStages
        Letter = '';
        if StageIdx == 1; Letter = 'A'; end
        chART.sub_plot([], Grid, [1, StageIdx], [], true, Letter, PlotProps);
        hold on

        BaseColor = StageColors(StageIdx, :);
        LegendHandles = [];
        LegendLabels = {};

        for SessionNum = 1:MaxSessions
            Spectra = squeeze(SpectraAll(ParticipantIdx, SessionNum, StageIdx, :));
            if all(isnan(Spectra)); continue; end

            Weight = SessionNum / MaxSessions;
            SessionColor = (1 - Weight) * [0.85 0.85 0.85] + Weight * BaseColor;

            h = plot(FrequenciesPeriodic, Spectra, 'Color', SessionColor, 'LineWidth', PlotProps.Line.Width);
            LegendHandles(end+1) = h; %#ok<AGROW>
            LegendLabels{end+1} = ['Session ', num2str(SessionNum)]; %#ok<AGROW>
        end

        chART.set_axis_properties(PlotProps)
        xlabel('Frequency (Hz)')
        if StageIdx == 1; ylabel('Periodic power (pp)'); end
        title(ScoringLabels{StageIdx})
        xlim(Parameters.FOOOF.FrequencyRange)
        ylim([-.05 1.2])

        if StageIdx == nStages && ~isempty(LegendHandles)
            legend(LegendHandles, LegendLabels, 'Location', 'northeast')
            set(legend, 'itemtokensize', [10 10])
        end
    end

    sgtitle(ParticipantId, 'FontSize', PlotProps.Text.TitleSize, 'FontName', PlotProps.Text.FontName)
    chART.save_figure(['AllSessions_', ParticipantId, '.png'], OutputFolder, PlotProps)
    close(gcf)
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