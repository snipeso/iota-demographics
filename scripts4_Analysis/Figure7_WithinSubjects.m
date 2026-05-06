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

load(fullfile(CacheDir, 'AllStagePeaksByBand.mat'), 'Metadata')

[Metadata, MetadataUnique_OG, Metadata1, Metadata2] = adjust_metadata(Metadata, true, 'Sessions');

IotaParticipants = unique(Metadata.Participant(Metadata.Session==1 & Metadata.R_PeakAmplitude_Iota > Parameters.AmplitudeThreshold));

Metadata = Metadata(ismember(Metadata.Participant, IotaParticipants), :);
[MetadataLongi, LongiParticipants] = select_longitudinal_data(Metadata);
nParticipants = numel(LongiParticipants);

StageColors = oscip.plot.get_stage_colors(ScoringIndexes);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Load spectral data, clean, and fill matrix
% SpectraAll: nParticipants x MaxSessions x nStages x nFreqs

SpectraAll = nan(nParticipants, MaxSessions, nStages, nFreqs);
FrequenciesPeriodic = [];

for ParticipantIdx = 1:nParticipants
    ParticipantId = LongiParticipants{ParticipantIdx};
    ParticipantRows = MetadataLongi(strcmp(MetadataLongi.Participant, ParticipantId), :);

    for SessionIdx = 1:MaxSessions
        Row = ParticipantRows(ParticipantRows.Session == SessionIdx, :);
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

        load(Filepath, 'EpochPower', 'Scoring', 'ScoringIndexes', 'Frequencies', 'Artefacts', 'Chanlocs');

        EpochPower = sprep.remove_artefacts(EpochPower,Artefacts);
        EpochPower = oscip.utils.adjust_negatives_smoothed_power(EpochPower);
        KeepChannels = labels2indexes(Parameters.Channels.coreEEG, Chanlocs);
        EpochPower = EpochPower(KeepChannels, :, :);

        [PeriodicStagePower, FrequenciesPeriodic] = oscip.compute.periodic_stage_power( ...
            EpochPower, Frequencies, Scoring, ScoringIndexes, 10, ...
            Parameters.FOOOF.FrequencyRange, Parameters.FOOOF.MedianSmoothSpan, Parameters.FOOOF.MeanSmoothSpan);

        % Average across channels: nFileStages x nFreqs
        ChanAvg = squeeze(mean(PeriodicStagePower, 1, 'omitnan'));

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