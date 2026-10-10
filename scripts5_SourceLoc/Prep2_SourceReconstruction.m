% Reconstruct broadband REM sources with a template EEG LCMV model.

clear
clc
close all

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

ProjectDir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(ProjectDir, 'functions', 'gpt'))
Parameters = sourcelocParameters();
Paths = Parameters.Paths;
ft_defaults
assert(strcmp(Parameters.Source.Method, 'lcmv') && Parameters.Source.FixedOrientation, ...
    'This pipeline currently implements fixed-orientation LCMV only.')

Files = sourceLocFiles(Paths.CleanREM, Parameters);
if ~exist(Paths.SourceReconstruction, 'dir')
    mkdir(Paths.SourceReconstruction)
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Run

for FileIdx = 1:numel(Files)

    CleanFile = fullfile(Files(FileIdx).folder, Files(FileIdx).name);
    Input = load(CleanFile);
    SelectionID = Input.SelectionID;
    OutputFile = fullfile(Paths.SourceReconstruction, Files(FileIdx).name);
    if exist(OutputFile, 'file') && ~Parameters.Refresh
        Header = load(OutputFile, 'SelectionID', 'Parameters');
        if isfield(Header, 'SelectionID') && isequal(Header.SelectionID, SelectionID) ...
                && isfield(Header, 'Parameters') && isequaln(Header.Parameters.Source, Parameters.Source) ...
                && isequaln(Header.Parameters.Paths.TemplateModel, Paths.TemplateModel) ...
                && isequaln(Header.Parameters.Paths.NormalSurface, Paths.NormalSurface) ...
                && isequaln(Header.Parameters.Paths.InflatedSurface, Paths.InflatedSurface) ...
                && isequaln(Header.Parameters.Paths.Atlas, Paths.Atlas)
            continue
        end
    end
    assert(strcmp(Input.Parameters.ProcessingLabel, Parameters.ProcessingLabel), ...
        'The clean file belongs to a different processing branch.')

    REMEEG = Input.REMEEG;
    [Geometry, HeadModel, Electrodes] = sourcelocGeometry(REMEEG, Parameters, Input.Info.MontageChanlocs);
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
    REMEEG.data = double(REMEEG.data);
    REMEEG.data = REMEEG.data - mean(REMEEG.data, 1);

    Data = [];
    Data.label = {REMEEG.chanlocs.labels}';
    Data.fsample = REMEEG.srate;
    Data.trial = cell(1, size(REMEEG.data, 3));
    Data.time = cell(size(Data.trial));
    for EpochIdx = 1:numel(Data.trial)
        Data.trial{EpochIdx} = REMEEG.data(:, :, EpochIdx);
        Data.time{EpochIdx} = (0:size(REMEEG.data, 2)-1)/REMEEG.srate;
    end

    % Each retained epoch is filtered separately; covariance never bridges
    % deleted sleep intervals. Broadband data remain unchanged for PSDs.
    Configuration = [];
    Configuration.hpfilter = 'yes';
    Configuration.hpfreq = Parameters.Source.CovarianceHighPass;
    Configuration.lpfilter = 'yes';
    Configuration.lpfreq = Parameters.Source.CovarianceFrequencyRange(2);
    Configuration.hpfilttype = 'but';
    Configuration.hpfiltord = 4;
    Configuration.hpfiltdir = 'twopass';
    CovarianceData = ft_preprocessing(Configuration, Data);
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
    Configuration.channel = Data.label;
    Configuration.sourcemodel.pos = Geometry.NormalSurface.pos;
    Configuration.sourcemodel.unit = 'mm';
    Configuration.sourcemodel.coordsys = 'mni';
    Configuration.reducerank = 3; % EEG leadfields have three orientations.
    Leadfield = ft_prepare_leadfield(Configuration);
    assert(isequal(Leadfield.label(:), Data.label(:)), 'Leadfield channel order changed.')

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
    Source.Filters = nan(size(Geometry.NormalSurface.pos, 1), numel(Data.label));
    for SourceIdx = 1:size(Source.Filters, 1)
        Filter = Reconstruction.avg.filter{SourceIdx};
        if isempty(Filter); continue; end
        assert(size(Filter, 1)==1, 'Expected a single fixed orientation per source.')
        Source.Filters(SourceIdx, :) = Filter;
    end
    Source.Positions = Geometry.NormalSurface.pos;
    Source.ParcelIndex = Geometry.ParcelIndex;
    Source.ParcelLabels = Geometry.ParcelLabels;
    Source.Geometry = Geometry;
    Source.ChannelLabels = Data.label;
    Source.Electrodes = Electrodes;
    Source.CovarianceRank = CovarianceRank;
    Source.CovarianceSingularValues = SingularValues;
    Source.Covariance = Timelock.cov;
    Source.Valid = all(isfinite(Source.Filters), 2);
    Source.Reference = 'average over saved final channels';
    Source.FieldTripVersion = ft_version;
    Source.CleanFile = CleanFile;
    Source.Metadata = Input.Metadata;
    Source.CustomBands = Input.CustomBands;
    Source.Parameters = Parameters;
    Source.OriginalEpochs = Input.OriginalEpochs;
    Source.SelectionID = SelectionID;

    Metadata = Input.Metadata;
    CustomBands = Input.CustomBands;
    OriginalEpochs = Input.OriginalEpochs;
    save(OutputFile, 'Source', 'CleanFile', 'Metadata', 'CustomBands', ...
        'OriginalEpochs', 'Parameters', 'SelectionID', '-v7.3')
    disp(['Finished ', OutputFile])
end
