% Reconstruct broadband REM sources with a template EEG LCMV model.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Refresh = false;
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
ft_defaults
assert(strcmp(Parameters.Source.Method, 'lcmv') && Parameters.Source.FixedOrientation, ...
    'This pipeline currently implements fixed-orientation LCMV only.')

Files = dir(fullfile(Paths.CleanREM, ['*_', Parameters.ProcessingLabel, '.mat']));
if ~exist(Paths.SourceReconstruction, 'dir')
    mkdir(Paths.SourceReconstruction)
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for FileIdx = 1:numel(Files)

    CleanFile = fullfile(Files(FileIdx).folder, Files(FileIdx).name);
    OutputFile = fullfile(Paths.SourceReconstruction, Files(FileIdx).name);
    if exist(OutputFile, 'file') && ~Refresh
        disp(['Already did ', Files(FileIdx).name])
        continue
    end
    clear ICAEEG
    load(CleanFile, 'ICAEEG', 'MontageChanlocs', 'Metadata', ...
        'CustomBands', 'OriginalEpochs', 'EpochLength', 'ProcessingLabel')
    assert(exist('ICAEEG', 'var') == 1, 'Regenerate this clean file with Prep1 Refresh=true to save ICAEEG.')
    assert(strcmp(ProcessingLabel, Parameters.ProcessingLabel), ...
        'The clean file belongs to a different processing branch.')
    EpochPoints = round(EpochLength*ICAEEG.srate);
    nEpochs = numel(OriginalEpochs);
    assert(ICAEEG.trials == 1 && ismatrix(ICAEEG.data) && ...
        size(ICAEEG.data, 2) == nEpochs*EpochPoints, ...
        'Expected concatenated REM data. Regenerate this file with Prep1 Refresh=true.')

    [Geometry, HeadModel, Electrodes] = sourcelocGeometry(ICAEEG, Parameters, MontageChanlocs);
    Figure = figure('Visible', 'off');
    ft_plot_headmodel(HeadModel, 'facealpha', 0.15)
    hold on
    ft_plot_sens(Electrodes, 'label', 'label')
    ft_plot_mesh(Geometry.NormalSurface, 'facealpha', 0.1, 'edgecolor', 'none')
    axis equal
    view(3)
    title('MNI template and aligned retained EGI electrodes')
    exportgraphics(Figure, [OutputFile(1:end-4), '_Geometry.png'])
    close(Figure)

    % Average reference over the same final channels used by the leadfield.
    % No additional Cz channel is introduced.
    ICAEEG.data = double(ICAEEG.data);
    ICAEEG.data = ICAEEG.data - mean(ICAEEG.data, 1);

    FieldTripEEG = [];
    FieldTripEEG.label = {ICAEEG.chanlocs.labels}';
    FieldTripEEG.fsample = ICAEEG.srate;
    % Keep EEGLAB data continuous; split only the FieldTrip covariance input.
    FieldTripEEG.trial = cell(1, nEpochs);
    FieldTripEEG.time = cell(size(FieldTripEEG.trial));
    for EpochIdx = 1:numel(FieldTripEEG.trial)
        Points = (EpochIdx-1)*EpochPoints+(1:EpochPoints);
        FieldTripEEG.trial{EpochIdx} = ICAEEG.data(:, Points);
        FieldTripEEG.time{EpochIdx} = (0:EpochPoints-1)/ICAEEG.srate;
    end

    % Each retained epoch is filtered separately; covariance never bridges
    % deleted sleep intervals. Broadband data remain unchanged for PSDs.
    Configuration = [];
    Configuration.hpfilter = 'yes';
    Configuration.hpfreq = Parameters.Source.CovarianceHighPass;
    Configuration.lpfilter = 'yes';
    Configuration.lpfreq = Parameters.Source.CovarianceFrequencyRange(2);
    Configuration.hpfilttype = Parameters.Source.CovarianceFilterType;
    Configuration.hpfiltord = Parameters.Source.CovarianceFilterOrder;
    Configuration.hpfiltdir = Parameters.Source.CovarianceFilterDirection;
    CovarianceData = ft_preprocessing(Configuration, FieldTripEEG);
    Configuration = [];
    Configuration.covariance = 'yes';
    Configuration.covariancewindow = 'all';
    Configuration.keeptrials = 'no';
    Timelock = ft_timelockanalysis(Configuration, CovarianceData);

    SingularValues = svd(Timelock.cov);
    CovarianceRank = nnz(SingularValues > SingularValues(1)*Parameters.Source.RankTolerance);
    assert(CovarianceRank >= 3, 'Insufficient numerical rank for source reconstruction.')

    Configuration = [];
    Configuration.elec = Electrodes;
    Configuration.headmodel = HeadModel;
    Configuration.channel = FieldTripEEG.label;
    Configuration.sourcemodel.pos = Geometry.NormalSurface.pos;
    Configuration.sourcemodel.unit = 'mm';
    Configuration.sourcemodel.coordsys = 'mni';
    Configuration.reducerank = Parameters.Source.LeadfieldRank;
    Leadfield = ft_prepare_leadfield(Configuration);
    assert(isequal(Leadfield.label(:), FieldTripEEG.label(:)), 'Leadfield channel order changed.')

    Configuration = [];
    Configuration.method = 'lcmv';
    Configuration.elec = Electrodes;
    Configuration.headmodel = HeadModel;
    Configuration.sourcemodel = Leadfield;
    Configuration.lcmv.lambda = Parameters.Source.Regularization;
    Configuration.lcmv.kappa = CovarianceRank;
    Configuration.lcmv.fixedori = 'yes';
    Configuration.lcmv.keepfilter = 'yes';
    Configuration.lcmv.keepmom = 'no';
    Reconstruction = ft_sourceanalysis(Configuration, Timelock);

    Source = [];
    Source.Filters = nan(size(Geometry.NormalSurface.pos, 1), numel(FieldTripEEG.label));
    for SourceIdx = 1:size(Source.Filters, 1)
        SourceFilter = Reconstruction.avg.filter{SourceIdx};
        if isempty(SourceFilter); continue; end
        assert(size(SourceFilter, 1)==1, 'Expected a single fixed orientation per source.')
        Source.Filters(SourceIdx, :) = SourceFilter;
    end
    Source.Positions = Geometry.NormalSurface.pos;
    Source.ParcelIndex = Geometry.ParcelIndex;
    Source.ParcelLabels = Geometry.ParcelLabels;
    Source.Geometry = Geometry;
    Source.ChannelLabels = FieldTripEEG.label;
    Source.Electrodes = Electrodes;
    Source.CovarianceRank = CovarianceRank;
    Source.CovarianceSingularValues = SingularValues;
    Source.Covariance = Timelock.cov;
    Source.Reference = 'average over saved final channels';
    Source.FieldTripVersion = ft_version;
    Source.CleanFile = CleanFile;
    Source.Metadata = Metadata;
    Source.CustomBands = CustomBands;
    Source.Parameters = Parameters;
    Source.OriginalEpochs = OriginalEpochs;
    Source.EpochLength = EpochLength;

    save(OutputFile, 'Source', 'CleanFile', 'Metadata', 'CustomBands', ...
        'OriginalEpochs', 'Parameters', '-v7.3')
    disp(['Finished ', OutputFile])
end
