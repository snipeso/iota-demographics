function Analysis8_ManualTopoScoring()
%%% GUI for manual topography scoring of iota REM peaks.
%%%
%%% LAYOUT
%%%   Top strip:    status bar | "Go to" field + button | "Go to last scored" button
%%%   Upper left:   topography of current recording (CustomTopographies, stage 5, band 5)
%%%   Upper right:  REM iota spectrum (oscip.plot.detected_peak)
%%%   Bottom row:   10 category slots (show example topo once one is assigned)
%%%
%%% KEY BINDINGS
%%%   1-9    select category 1-9
%%%   0      select category 10
%%%   D      toggle double-peak flag (nPeaks = 2)
%%%   E      set current recording as example for the selected category
%%%   X      clear current row (save TopoType=0, nPeaks=0) and advance
%%%   Enter  save pending inputs and advance to next recording
%%%          if no inputs were pending, advance without saving
%%%   other  warning printed to command window
%%%
%%% SKIP CONTROLS
%%%   "Go to" field + Go button: jump to any recording by row number
%%%   "Go to last scored" button: jump to the recording after the last one with a saved value
%%%
%%% VIEWING ORDER
%%%   Recordings are presented in a randomized order to remove ordering bias.
%%%   The random order is picked once and cached (regenerated only if the
%%%   recording count changes). The MetadataManual output table stays in the
%%%   original recording order — only the on-screen sequence is randomized.
%%%   The x / x counter reflects the position within the random order.
%%%
%%% OUTPUT
%%%   ManualTopoScoring.mat: cache file updated on every Enter/X
%%%     MetadataManual  full Metadata table (from AllStagePeaksByBand.mat) with added columns:
%%%       TopoType  category 1-10 (0 = not yet classified)
%%%       nPeaks    2 if double peak flagged, else 0
%%%   GuiCache.mat: saves the random viewing order, the current position in it,
%%%     the last viewed recording index, and example indexes per category

clc
close all
clear

disp(mfilename('fullpath'))

Parameters        = analysisParameters();
Paths             = Parameters.Paths;
PlotProps         = Parameters.PlotProps.Manuscript;
OutputCachePath   = fullfile(Paths.Cache, 'ManualTopoScoring.mat');
GUICachePath      = fullfile(Paths.Cache, 'GuiCache.mat');

%%% load topography cache (recording x channel x stage x band)
tmp                = load(fullfile(Paths.Cache, 'Topographies.mat'));
Chanlocs           = tmp.Chanlocs;           % EEG channels (for main topo)
CustomTopographies = tmp.CustomTopographies;
BandLabels         = tmp.BandLabels;
clear tmp

%%% load spectra cache (recording x channel x stage x frequency)
tmp2                = load(fullfile(Paths.Cache, 'AllStagePeaksByBand.mat'));
AllPeriodicSpectra  = tmp2.AllPeriodicSpectra;
AllPeriodicPeaks    = tmp2.AllPeriodicPeaks;
FrequenciesPeriodic = tmp2.FrequenciesPeriodic;
ScoringIndexes      = tmp2.ScoringIndexes;
BaseMetadata        = tmp2.Metadata;         % full metadata with peak frequency columns
clear tmp2

nRecordings = size(BaseMetadata, 1);

%%% sanity check: all arrays must have the same number of rows
nTopos    = size(CustomTopographies, 1);
nSpectra  = size(AllPeriodicSpectra,  1);
nPeaks    = size(AllPeriodicPeaks,    1);
if nTopos ~= nRecordings || nSpectra ~= nRecordings || nPeaks ~= nRecordings
    error('Row count mismatch — Metadata: %d, Topographies: %d, Spectra: %d, Peaks: %d', ...
        nRecordings, nTopos, nSpectra, nPeaks);
end

%%% load or init MetadataManual
%%% (if cache exists, restore previous scoring; otherwise start from BaseMetadata)
if exist(OutputCachePath, 'file')
    loaded         = load(OutputCachePath, 'MetadataManual');
    MetadataManual = loaded.MetadataManual;
    if height(MetadataManual) ~= nRecordings
        warning(['MetadataManual cache has %d rows but BaseMetadata has %d rows — ' ...
                 'rebuilding MetadataManual using Participant+Session as keys.'], ...
                height(MetadataManual), nRecordings);
        BackupPath = fullfile(Paths.Cache, ...
            ['cachegui_', char(datetime('now', 'Format', 'yyyyMMdd_HHmmss')), '.mat']);
        copyfile(OutputCachePath, BackupPath);
        fprintf('Backed up original cache to %s\n', BackupPath);
        Rebuilt          = BaseMetadata;
        Rebuilt.TopoType = zeros(nRecordings, 1);
        Rebuilt.nPeaks   = zeros(nRecordings, 1);
        cachedKeys       = strcat(string(MetadataManual.Participant), '_', string(MetadataManual.Session));
        baseKeys         = strcat(string(BaseMetadata.Participant),   '_', string(BaseMetadata.Session));
        [tf, loc]        = ismember(baseKeys, cachedKeys);
        Rebuilt.TopoType(tf) = MetadataManual.TopoType(loc(tf));
        Rebuilt.nPeaks(tf)   = MetadataManual.nPeaks(loc(tf));
        MetadataManual   = Rebuilt;
        save(OutputCachePath, 'MetadataManual');
    end
else
    MetadataManual = BaseMetadata;
    if ~ismember('TopoType', MetadataManual.Properties.VariableNames)
        MetadataManual.TopoType = zeros(nRecordings, 1);
    end
    if ~ismember('nPeaks', MetadataManual.Properties.VariableNames)
        MetadataManual.nPeaks = zeros(nRecordings, 1);
    end
end

%%% load or init GUI cache
%%% RandomOrder is the permutation that defines the on-screen sequence: the
%%% k-th recording shown is RandomOrder(k). Position is the user's place in it.
%%% CurrentIdx (= RandomOrder(Position)) is the actual data-array row, so all
%%% indexing and the MetadataManual output table stay in original order.
if exist(GUICachePath, 'file')
    cache = load(GUICachePath);
    if isfield(cache, 'ExampleIndexes')
        ExampleIndexes = cache.ExampleIndexes;
    else
        ExampleIndexes = zeros(1, 10);
    end
    hadRandomOrder = isfield(cache, 'RandomOrder') && numel(cache.RandomOrder) == nRecordings;
    if hadRandomOrder
        RandomOrder = cache.RandomOrder;
    else
        RandomOrder = randperm(nRecordings);
    end
    if isfield(cache, 'Position') && hadRandomOrder
        Position = cache.Position;
    elseif isfield(cache, 'LastIndex') && hadRandomOrder
        Position = find(RandomOrder == cache.LastIndex, 1);
        if isempty(Position); Position = 1; end
    else
        Position = 1;
    end
else
    RandomOrder    = randperm(nRecordings);
    Position       = 1;
    ExampleIndexes = zeros(1, 10);
end
Position   = max(1, min(Position, nRecordings));
CurrentIdx = RandomOrder(Position);

%%% pending input state (cleared after each Enter/X)
PendingCategory   = 0;    % 0 = none selected; 1-10 = category
PendingDoublePeak = false;

%%% create figure
Fig = figure('Units', 'centimeters', 'Position', [2 2 35 20], ...
    'Name', 'Manual Topo Scoring', 'NumberTitle', 'off', ...
    'Color', 'w', 'WindowKeyPressFcn', @handleKey);

%%% axes: main topo (upper left)
AxMain = axes('Parent', Fig, 'Units', 'normalized', 'Position', [0.04 0.38 0.18 0.50]);

%%% axes: REM spectrum (upper right)
AxSpec = axes('Parent', Fig, 'Units', 'normalized', 'Position', [0.34 0.38 0.60 0.50]);

%%% axes: category example slots (bottom row, labeled 1-9 then 0 for 10)
AxCat = gobjects(1, 10);
for i = 1:10
    AxCat(i) = axes('Parent', Fig, 'Units', 'normalized', ...
        'Position', [0.01 + (i-1)*0.099, 0.03, 0.088, 0.22]);
    title(AxCat(i), num2str(mod(i, 10)));
end

%%% controls
StatusText = uicontrol('Parent', Fig, 'Style', 'text', ...
    'Units', 'normalized', 'Position', [0.01 0.94 0.50 0.05], ...
    'HorizontalAlignment', 'left', 'FontSize', 9, 'BackgroundColor', 'w', ...
    'String', '');

uicontrol('Parent', Fig, 'Style', 'text', 'String', 'Go to:', ...
    'Units', 'normalized', 'Position', [0.53 0.94 0.07 0.05], ...
    'FontSize', 9, 'BackgroundColor', 'w');

SkipField = uicontrol('Parent', Fig, 'Style', 'edit', ...
    'Units', 'normalized', 'Position', [0.60 0.94 0.07 0.05], 'FontSize', 9, ...
    'Callback', @(~,~) skipToIndex());

uicontrol('Parent', Fig, 'Style', 'pushbutton', 'String', 'Go', ...
    'Units', 'normalized', 'Position', [0.68 0.94 0.05 0.05], 'FontSize', 9, ...
    'Callback', @(~,~) skipToIndex());

uicontrol('Parent', Fig, 'Style', 'pushbutton', 'String', 'Go to last scored', ...
    'Units', 'normalized', 'Position', [0.74 0.94 0.24 0.05], 'FontSize', 9, ...
    'Callback', @(~,~) skipToLastScored());

%%% populate existing category examples and show first recording
for i = 1:10
    if ExampleIndexes(i) > 0
        plotCategorySlot(i);
    end
end
plotRecording();

%%% -----------------------------------------------------------------------
%%% nested functions — share workspace with outer function

    function handleKey(~, event)
    if isequal(gco, SkipField)
        return
    end
    ch = event.Character;
    switch ch
        case {'1','2','3','4','5','6','7','8','9'}
            PendingCategory = str2double(ch);
            updateStatus();
        case '0'
            PendingCategory = 10;
            updateStatus();
        case {'d','D'}
            PendingDoublePeak = ~PendingDoublePeak;
            updateStatus();
        case {'e','E'}
            if PendingCategory > 0
                ExampleIndexes(PendingCategory) = CurrentIdx;
                plotCategorySlot(PendingCategory);
                saveGUICache();
                restoreTitle();
            else
                disp('WARNING: select a category (1-9 or 0) before pressing E')
            end
        case {'x','X'}
            commitRow(0, 0);
            advance();
        otherwise
            if strcmp(event.Key, 'return')
                if PendingCategory > 0 || PendingDoublePeak
                    newTopoType = MetadataManual.TopoType(CurrentIdx);
                    newNPeaks   = MetadataManual.nPeaks(CurrentIdx);
                    if PendingCategory > 0
                        newTopoType = PendingCategory;
                    end
                    if PendingDoublePeak
                        newNPeaks = 2;
                    end
                    commitRow(newTopoType, newNPeaks);
                end
                PendingCategory   = 0;
                PendingDoublePeak = false;
                advance();
            elseif strcmp(event.Key, 'rightarrow')
                if PendingCategory > 0 || PendingDoublePeak
                    newTopoType = MetadataManual.TopoType(CurrentIdx);
                    newNPeaks   = MetadataManual.nPeaks(CurrentIdx);
                    if PendingCategory > 0;   newTopoType = PendingCategory;         end
                    if PendingDoublePeak;      newNPeaks   = 2;                       end
                    commitRow(newTopoType, newNPeaks);
                end
                PendingCategory   = 0;
                PendingDoublePeak = false;
                advance();
            elseif strcmp(event.Key, 'leftarrow')
                if PendingCategory > 0 || PendingDoublePeak
                    newTopoType = MetadataManual.TopoType(CurrentIdx);
                    newNPeaks   = MetadataManual.nPeaks(CurrentIdx);
                    if PendingCategory > 0;   newTopoType = PendingCategory;         end
                    if PendingDoublePeak;      newNPeaks   = 2;                       end
                    commitRow(newTopoType, newNPeaks);
                end
                PendingCategory   = 0;
                PendingDoublePeak = false;
                retreat();
            elseif ~isempty(ch)
                disp(['WARNING: unrecognized key: ', ch])
            end
    end
    end


    function commitRow(topoType, nPeaks)
    MetadataManual.TopoType(CurrentIdx) = topoType;
    MetadataManual.nPeaks(CurrentIdx)   = nPeaks;
    save(OutputCachePath, 'MetadataManual');
    % auto-set placeholder example for this category if none exists yet
    if topoType > 0 && ExampleIndexes(topoType) == 0
        ExampleIndexes(topoType) = CurrentIdx;
        plotCategorySlot(topoType);
        saveGUICache();
        restoreTitle();
    end
    end


    function advance()
    if Position < nRecordings
        Position = Position + 1;
    end
    plotRecording();
    end


    function tf = shouldSkip(idx)
    IotaIdx = find(strcmp(BandLabels, 'Iota'), 1);
    tf = all(isnan(CustomTopographies(idx, :, 5, 5))) || ...
         isnan(AllPeriodicPeaks(idx, 5, IotaIdx, 1));
    end


    function retreat()
    if Position > 1
        Position = Position - 1;
    end
    while Position > 1 && shouldSkip(RandomOrder(Position))
        Position = Position - 1;
    end
    plotRecording();
    end


    function plotRecording()
    while Position < nRecordings && shouldSkip(RandomOrder(Position))
        Position = Position + 1;
    end
    CurrentIdx = RandomOrder(Position);
    saveGUICache();
    figure(Fig);
    if ismember('ParticipantOriginal', MetadataManual.Properties.VariableNames)
        p = MetadataManual.ParticipantOriginal{CurrentIdx};
        s = ['Session', num2str(MetadataManual.SessionOriginal(CurrentIdx))];
    else
        p = MetadataManual.Participant{CurrentIdx};
        s = ['Session', num2str(MetadataManual.Session(CurrentIdx))];
    end
    disp(['currently doing ', p, '_', MetadataManual.Dataset{CurrentIdx}, '_', s, '.mat'])

    try
        % main topography: REM iota (stage 5, band 5)
        cla(AxMain);
        axes(AxMain); %#ok<LAXES>
        chART.plot.eeglab_topoplot(squeeze(CustomTopographies(CurrentIdx, :, 5, 5)), Chanlocs, [], [], [], 'Linear', PlotProps);
        axes(AxMain); %#ok<LAXES>
        chART.plot.vertical_text(sprintf('%d / %d', Position, nRecordings), 0.05, 0.5, PlotProps);
        restoreTitle();
    catch ME
        disp(['Topo error: ', ME.message])
    end

    try
        % REM iota spectrum — delete and recreate axes to guarantee a clean slate
        delete(AxSpec);
        AxSpec = axes('Parent', Fig, 'Units', 'normalized', 'Position', [0.34 0.38 0.60 0.50]);
        if any(~isnan(AllPeriodicSpectra(CurrentIdx, :, :, :)), 'all')
            PeriodicStagePower = squeeze(AllPeriodicSpectra(CurrentIdx, :, :, :));
            PeaksByStageByBand = squeeze(AllPeriodicPeaks(CurrentIdx, :, :, :));
            oscip.plot.detected_peak(PeriodicStagePower, FrequenciesPeriodic, PeaksByStageByBand, ScoringIndexes==1, strcmp(BandLabels, 'Iota'))
        end
        if MetadataManual.nPeaks(CurrentIdx) == 2
            title(AxSpec, 'Double peak');
        end
    catch ME
        disp(['Spectrum error: ', ME.message])
    end

    updateStatus();
    drawnow;
    end


    function plotCategorySlot(catIdx)
    recIdx = ExampleIndexes(catIdx);
    if recIdx < 1 || recIdx > nRecordings; return; end
    ax = AxCat(catIdx);
    cla(ax);
    axes(ax); %#ok<LAXES>
    chART.plot.eeglab_topoplot(squeeze(CustomTopographies(recIdx, :, 5, 5)), Chanlocs, [], [], [], 'Linear', PlotProps);
    title(ax, num2str(mod(catIdx, 10)));
    end


    function restoreTitle()
    savedType = MetadataManual.TopoType(CurrentIdx);
    if savedType > 0
        title(AxMain, num2str(savedType));
    else
        title(AxMain, '');
    end
    end


    function updateStatus()
    catStr = num2str(PendingCategory);
    if PendingCategory == 0; catStr = 'none'; end
    dpStr = 'No';
    if PendingDoublePeak; dpStr = 'Yes'; end
    saved = MetadataManual.TopoType(CurrentIdx);
    set(StatusText, 'String', sprintf( ...
        'Rec %d/%d  |  Saved type: %d  |  Pending: cat=%s  dbl-peak=%s', ...
        Position, nRecordings, saved, catStr, dpStr));
    end


    function skipToIndex()
    % "Go to" jumps to a position in the random viewing order (the x / x value)
    val = str2double(get(SkipField, 'String'));
    if ~isnan(val) && val >= 1 && val <= nRecordings
        Position          = round(val);
        PendingCategory   = 0;
        PendingDoublePeak = false;
        plotRecording();
    end
    figure(Fig);
    end


    function skipToLastScored()
    scored = find(MetadataManual.TopoType > 0 | MetadataManual.nPeaks > 0);
    if isempty(scored)
        disp('No recordings scored yet.')
        return
    end
    % "last scored" = the furthest position in the random order that is scored
    [~, scoredPositions] = ismember(scored, RandomOrder);
    Position          = min(max(scoredPositions) + 1, nRecordings);
    PendingCategory   = 0;
    PendingDoublePeak = false;
    plotRecording();
    figure(Fig);
    end


    function saveGUICache()
    LastIndex = CurrentIdx; %#ok<NASGU>
    save(GUICachePath, 'LastIndex', 'Position', 'RandomOrder', 'ExampleIndexes', 'MetadataManual');
    end

end
