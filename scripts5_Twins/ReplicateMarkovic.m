% UNUSED: replication of Markovic et al. (2018), not an analysis reported in V2.2.
% ReplicateMarkovic: replicates the analyses and figures from
% Markovic et al. 2018, "Heritability of Sleep EEG Topography in Adolescence:
% Results from a Longitudinal Twin Study" (Scientific Reports).
%
% Run Analysis1_Twins.m first to produce TwinData.mat (with LogTopographies,
% StandardTopographies, PeriodicTopographies, MetadataStruct and the
% LogCorr / PeriodicCorr / CustomPeriodicCorr columns).
%
% Departures from the paper:
%   * Single timepoint -- the "Self" reliability group is skipped.
%   * 5 bands available (Theta, Alpha, Sigma, Beta, Iota) instead of the
%     paper's 8. Iota (~25-40 Hz) covers the paper's Gamma1 (24-34 Hz) and
%     Gamma2 (34-44 Hz); Delta is not in the local Bands struct.
%   * NREMS is built by Fisher-z averaging the per-stage (N3, N2, N1)
%     correlations rather than concatenating epochs upstream. (Same channel-
%     wise procedure; the only difference is where the within-NREMS pooling
%     happens.)

clear
clc
close all


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Parameters

Parameters     = twinParameters();
CacheFolder    = Parameters.Paths.Cache;
ResultsFolder  = check_folder(fullfile(Parameters.Paths.Results, 'Markovic'));
PlotProps      = Parameters.PlotProps.Manuscript;

load(fullfile(CacheFolder, 'TwinData.mat'), ...
    'MetadataStruct', 'LogTopographies', 'StandardTopographies', ...
    'PeriodicTopographies', 'Bands', 'BandLabels', ...
    'ScoringLabels', 'ScoringIndexes', 'Chanlocs')

nBands  = numel(BandLabels);
nStages = numel(ScoringIndexes);
nPairs  = size(MetadataStruct.Twin1, 1);

PowerTypes  = {'Log', 'Periodic', 'CustomPeriodic'};
PowerLabels = {'Log power', 'Periodic power', 'Custom-band periodic power'};
PowerTopos  = {LogTopographies, StandardTopographies, PeriodicTopographies};

NREMIdxs  = find(ismember(ScoringIndexes, [-3 -2 -1]));   % N3, N2, N1
REMIdx    = find(ScoringIndexes == 1);

Zygosity1 = MetadataStruct.Twin1.Zygosity;
MZPairs   = find(Zygosity1 == 1);
DZPairs   = find(Zygosity1 == 2);
nMZ       = numel(MZPairs);
nDZ       = numel(DZPairs);

GroupColors = struct( ...
    'MZ', chART.color_picker(1, '', 'purple'), ...
    'DZ', chART.color_picker(1, '', 'yellow'), ...
    'NR', [.55 .55 .55]);
GroupNames  = {'MZ', 'DZ', 'NR'};
GroupLabels = {'Monozygotic', 'Dizygotic', 'Non-related'};
BarColors = [GroupColors.MZ; GroupColors.DZ; GroupColors.NR];

fprintf('\n%s\n  Markovic 2018 replication\n%s\n', repmat('=',1,72), repmat('=',1,72));
fprintf('Twin pairs: %d MZ, %d DZ (n total individuals = %d).\n', nMZ, nDZ, 2*nPairs);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Build long-format correlation tables (z-transformed) per power type
% PairCorr_<PowerType>(PairIdx, StageIdx, BandIdx) -- already saved in metadata
% Reconstruct the per-pair arrays from MetadataStruct.Twin1 (same in Twin2).

PairCorr = struct();
for PowerIdx = 1:numel(PowerTypes)
    Measure = [PowerTypes{PowerIdx}, 'Corr'];
    Arr = nan(nPairs, nStages, nBands);
    for StageIdx = 1:nStages
        for BandIdx = 1:nBands
            ColName = [ScoringLabels{StageIdx}, '_', Measure, '_', BandLabels{BandIdx}];
            if ismember(ColName, MetadataStruct.Twin1.Properties.VariableNames)
                Arr(:, StageIdx, BandIdx) = MetadataStruct.Twin1.(ColName);
            end
        end
    end
    PairCorr.(PowerTypes{PowerIdx}) = Arr;
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Build the Non-Related (NR) group: every cross-pair, cross-individual pair
% Vectorised: for each (state, band) compute the full nIndiv x nIndiv corr
% matrix once and read off the off-diagonal entries that are not twin pairs.

nIndiv  = 2 * nPairs;
PairOf  = repelem((1:nPairs)', 2);            % nIndiv x 1: which pair each individual belongs to
[II, JJ] = meshgrid(1:nIndiv, 1:nIndiv);
NRMask  = (II < JJ) & (PairOf(II) ~= PairOf(JJ));  % upper triangle, exclude twin pairs
NRMask  = NRMask(:);
nNR     = nnz(NRMask);

NRCorr = struct();
for PowerIdx = 1:numel(PowerTypes)
    % Permute [Pair Twin Ch Stage Band] -> [Twin Pair Ch Stage Band], then
    % collapse [Twin, Pair] -> Indiv (column-major) so Indiv 2i-1/2i are the
    % two twins of pair i.
    Topo     = PowerTopos{PowerIdx};
    TopoIndv = reshape(permute(Topo, [2 1 3 4 5]), nIndiv, [], nStages, nBands);

    Arr = nan(nNR, nStages, nBands);
    for StageIdx = 1:nStages
        for BandIdx = 1:nBands
            M = squeeze(TopoIndv(:, :, StageIdx, BandIdx))';   % nCh x nIndiv
            if all(isnan(M), 'all'); continue; end
            R = corr(M, 'Rows', 'pairwise');                    % nIndiv x nIndiv
            Arr(:, StageIdx, BandIdx) = R(NRMask);
        end
    end
    NRCorr.(PowerTypes{PowerIdx}) = Arr;
end

fprintf('Constructed %d non-related (NR) pairs.\n', nNR);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Aggregate per-stage to NREMS via Fisher-z, keep REMS as-is
% Build CorrZ.(PowerType).(GroupName) = N x State x Band  (z-transformed r)

States      = {'NREMS', 'REMS'};
nStates     = numel(States);

CorrR = struct();   % raw r
CorrZ = struct();   % Fisher-z transformed

for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    GroupArrs = struct('MZ', PairCorr.(PT)(MZPairs, :, :), ...
                       'DZ', PairCorr.(PT)(DZPairs, :, :), ...
                       'NR', NRCorr.(PT));

    for g = 1:numel(GroupNames)
        Raw   = GroupArrs.(GroupNames{g});       % N x Stage x Band
        RawZ  = atanh(min(max(Raw, -.999), .999));
        ZByState = nan(size(RawZ, 1), nStates, nBands);
        RByState = nan(size(RawZ, 1), nStates, nBands);
        % NREMS = Fisher-z mean across N3,N2,N1
        ZByState(:, 1, :) = mean(RawZ(:, NREMIdxs, :), 2, 'omitnan');
        ZByState(:, 2, :) = RawZ(:, REMIdx, :);
        RByState(:, 1, :) = tanh(ZByState(:, 1, :));
        RByState(:, 2, :) = tanh(ZByState(:, 2, :));
        CorrR.(PT).(GroupNames{g}) = RByState;
        CorrZ.(PT).(GroupNames{g}) = ZByState;
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Group x Band x State ANOVA on Fisher-z correlations (per power type)
% Mirrors the Markovic 3-way ANOVA (Table 2). Group = MZ/DZ/NR.

section_header('Three-way ANOVA on Fisher-z correlations (Group x Band x State)')

for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    fprintf('\n--- %s ---\n', PowerLabels{PowerIdx});

    % Build per-group long-format chunks and vertcat once.
    Chunks = cell(numel(GroupNames), 1);
    for g = 1:numel(GroupNames)
        Z = CorrZ.(PT).(GroupNames{g});    % N x nStates x nBands
        N = size(Z, 1);
        [SS, ST, SB] = ndgrid(1:N, 1:nStates, 1:nBands);
        SS = SS(:); ST = ST(:); SB = SB(:);
        Zflat = Z(:);
        Valid = isfinite(Zflat);
        if ~any(Valid); continue; end

        Chunks{g} = table(Zflat(Valid), ...
            repmat(GroupNames(g), nnz(Valid), 1), ...
            States(ST(Valid))',  ...
            BandLabels(SB(Valid)), ...
            compose('%s_%d', GroupNames{g}, SS(Valid)), ...
            'VariableNames', {'Z', 'Group', 'State', 'Band', 'Subject'});
    end
    Chunks = Chunks(~cellfun('isempty', Chunks));
    if isempty(Chunks); continue; end
    LongRows = vertcat(Chunks{:});
    LongRows.Group = categorical(LongRows.Group);
    LongRows.State = categorical(LongRows.State);
    LongRows.Band  = categorical(LongRows.Band);

    try
        Mdl = fitlme(LongRows, 'Z ~ Group*State*Band + (1|Subject)');
        A   = anova(Mdl);
        disp(A)
    catch ME
        warning('LME failed for %s: %s', PT, ME.message);
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Group mean correlation per band/state (used to draw Fig 2 / 3)

GroupMeanR = struct();
for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    Means = nan(numel(GroupNames), nStates, nBands);
    for g = 1:numel(GroupNames)
        Z = CorrZ.(PT).(GroupNames{g});
        ZMean = squeeze(mean(Z, 1, 'omitnan'));
        Means(g, :, :) = tanh(ZMean);
    end
    GroupMeanR.(PT) = Means;
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% MZ vs DZ pairwise comparison per band/state
% Each twin pair contributes one Fisher-z value; MZ vs DZ is a between-
% subjects two-sample t-test on those z values (matches the post-hoc tests
% reported in Markovic 2018 Figures 2-3).

section_header('MZ vs DZ correlation difference per band/state (two-sample t on Fisher z)')

MZDZPvals = struct();
for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    fprintf('\n--- %s ---\n', PowerLabels{PowerIdx});
    Pmat = nan(nStates, nBands);
    for StateIdx = 1:nStates
        for BandIdx = 1:nBands
            zMZ = CorrZ.(PT).MZ(:, StateIdx, BandIdx); zMZ = zMZ(isfinite(zMZ));
            zDZ = CorrZ.(PT).DZ(:, StateIdx, BandIdx); zDZ = zDZ(isfinite(zDZ));
            if numel(zMZ) < 3 || numel(zDZ) < 3; continue; end
            rMZ = tanh(mean(zMZ));
            rDZ = tanh(mean(zDZ));
            [~, p, ~, stats] = ttest2(zMZ, zDZ);
            Pmat(StateIdx, BandIdx) = p;
            fprintf('  %-5s | %-6s : rMZ=%s, rDZ=%s, t_unpaired=%.2f, p %s (N=%s vs %s)\n', ...
                BandLabels{BandIdx}, States{StateIdx}, ...
                r_string(rMZ), r_string(rDZ), stats.tstat, ...
                p_relation_string(p), n_string(numel(zMZ)), n_string(numel(zDZ)));
        end
    end
    MZDZPvals.(PT) = Pmat;
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Falconer's ACE per band / state / power type (Table-equivalent of Fig 5)

section_header('Falconer ACE decomposition (h^2 and c^2 by band, state, power type)')

ACEResults = struct();
for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    fprintf('\n--- %s ---\n', PowerLabels{PowerIdx});
    H2 = nan(nStates, nBands);
    C2 = nan(nStates, nBands);
    E2 = nan(nStates, nBands);
    for StateIdx = 1:nStates
        for BandIdx = 1:nBands
            zMZ = CorrZ.(PT).MZ(:, StateIdx, BandIdx); zMZ = zMZ(isfinite(zMZ));
            zDZ = CorrZ.(PT).DZ(:, StateIdx, BandIdx); zDZ = zDZ(isfinite(zDZ));
            if numel(zMZ) < 3 || numel(zDZ) < 3; continue; end
            rMZ = tanh(mean(zMZ));
            rDZ = tanh(mean(zDZ));
            [Frag, ACE] = falconer_fragment(rMZ, rDZ);
            H2(StateIdx, BandIdx) = ACE(1);
            C2(StateIdx, BandIdx) = ACE(2);
            E2(StateIdx, BandIdx) = ACE(3);
            fprintf('  %-5s | %-6s : %s\n', ...
                BandLabels{BandIdx}, States{StateIdx}, Frag);
        end
    end
    ACEResults.(PT).H2 = H2;
    ACEResults.(PT).C2 = C2;
    ACEResults.(PT).E2 = E2;
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% NREM vs REM topography correlation per band, averaged across subjects
% Markovic Table 3: how similar is the topographic distribution between
% NREMS and REMS, computed per individual and then averaged.

section_header('NREMS vs REMS topographic similarity per band (Markovic Table 3)')

for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    fprintf('\n--- %s ---\n', PowerLabels{PowerIdx});
    Topo = PowerTopos{PowerIdx};   % nPairs x 2 x nCh x nStages x nBands
    for BandIdx = 1:nBands
        Rs = [];
        for PairIdx = 1:nPairs
            for TwinIdx = 1:2
                NREMVec = squeeze(mean(Topo(PairIdx, TwinIdx, :, NREMIdxs, BandIdx), 4, 'omitnan'));
                REMVec  = squeeze(Topo(PairIdx, TwinIdx, :, REMIdx, BandIdx));
                Valid = isfinite(NREMVec) & isfinite(REMVec);
                if nnz(Valid) >= 3
                    Rs(end+1) = corr(NREMVec(Valid), REMVec(Valid)); %#ok<SAGROW>
                end
            end
        end
        if isempty(Rs); continue; end
        ZBar = mean(atanh(min(max(Rs, -.999), .999)));
        rBar = tanh(ZBar);
        % one-sample t against zero on the z-transformed r values
        [~, p] = ttest(atanh(min(max(Rs,-.999),.999)));
        fprintf('  %-5s : %s (N = %d)\n', BandLabels{BandIdx}, ...
            corr_fragment(rBar, p, numel(Rs)));
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure 1: correlation vs band, one line per group, one panel per state.
% Matches Markovic Fig 1 layout (1x2 grid here -- only one timepoint).

StateColors = struct('NREMS', [0.10 0.50 0.40], 'REMS',  [0.55 0.10 0.10]);

for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    Means = GroupMeanR.(PT);    % nGroups x nStates x nBands

    figure('Units','centimeters','Position',[0 0 22 8])
    for StateIdx = 1:nStates
        subplot(1, nStates, StateIdx); hold on
        for g = 1:numel(GroupNames)
            plot(1:nBands, squeeze(Means(g, StateIdx, :)), '-o', ...
                'Color', BarColors(g, :), 'MarkerFaceColor', BarColors(g, :), ...
                'LineWidth', 1.5, 'DisplayName', GroupLabels{g})
        end
        xticks(1:nBands); xticklabels(BandLabels)
        xlabel('Band'); ylabel('Correlation (r)')
        ylim([0 1]); xlim([.5 nBands+.5])
        title(States{StateIdx})
        if StateIdx == nStates
            legend('Location', 'eastoutside')
        end
        chART.set_axis_properties(PlotProps)
    end
    sgtitle(['Markovic Fig 1 -- ', PowerLabels{PowerIdx}])
    chART.save_figure(['Fig1_CorrByBand_', PT, '.png'], ResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure 4: example MZ + DZ pair topographies (NREMS).
% Layout matches paper: 4x4 grid of topos. Rows 1-2 = MZ, rows 3-4 = DZ.
% Cols 1-2 = example Pair 1, cols 3-4 = example Pair 2.
% Within each 2x2 pair tile: rows = twin1/twin2, cols = two bands.

BandsForExample = {'Sigma', 'Iota'};   % project's analogue of Markovic's delta/sigma
StageForExample = find(ScoringIndexes == -2);   % N2 (best-sampled NREM stage)
nExPerGroup     = 2;

ExampleSelection = struct( ...
    'MZ', MZPairs(1:min(nExPerGroup, nMZ)), ...
    'DZ', DZPairs(1:min(nExPerGroup, nDZ)));

BandIdxsToPlot = arrayfun(@(b) find(strcmp(BandLabels, b)), string(BandsForExample));

for PowerIdx = 1:numel(PowerTypes)
    PT   = PowerTypes{PowerIdx};
    Topo = PowerTopos{PowerIdx};
    nExMZ = numel(ExampleSelection.MZ);
    nExDZ = numel(ExampleSelection.DZ);
    nGridCols = 2 * max(nExMZ, nExDZ);

    figure('Units','centimeters','Position',[0 0 4*nGridCols + 4, 16])
    sgtitle(['Markovic Fig 4 -- ', PowerLabels{PowerIdx}, ' (N2 example topographies)'])

    GroupOrder = {'MZ', 'DZ'};
    for GroupRowIdx = 1:2
        ZName = GroupOrder{GroupRowIdx};
        Pairs = ExampleSelection.(ZName);
        for ExIdx = 1:numel(Pairs)
            PairIdx = Pairs(ExIdx);

            % per-pair color scale across both twins and both bands
            PairBlock = squeeze(Topo(PairIdx, :, :, StageForExample, BandIdxsToPlot));
            CLim = [min(PairBlock(:),[],'omitnan'), max(PairBlock(:),[],'omitnan')];
            if any(~isfinite(CLim)) || CLim(1) == CLim(2); CLim = []; end

            for BandPosIdx = 1:numel(BandIdxsToPlot)
                BandIdx = BandIdxsToPlot(BandPosIdx);
                for TwinIdx = 1:2
                    % Rows: GroupRow×Band  Cols: ExPair×Twin (matches paper Fig 4)
                    Row = (GroupRowIdx-1)*2 + BandPosIdx;
                    Col = (ExIdx-1)*2 + TwinIdx;
                    subplot(4, nGridCols, (Row-1)*nGridCols + Col)
                    D = squeeze(Topo(PairIdx, TwinIdx, :, StageForExample, BandIdx));
                    if ~all(isnan(D))
                        chART.plot.eeglab_topoplot(D, Chanlocs, [], CLim, '', 'Linear', PlotProps);
                    else
                        axis off
                    end
                    if BandPosIdx == 1 && TwinIdx == 1
                        title([ZName ' Pair ' num2str(PairIdx) ' -- Twin 1'])
                    elseif BandPosIdx == 1 && TwinIdx == 2
                        title('Twin 2')
                    end
                    if Col == 1
                        chART.plot.vertical_text([BandLabels{BandIdx}, ' power'], .10, .5, PlotProps)
                    end
                end
            end
        end
    end
    chART.save_figure(['Fig4_Examples_', PT, '.png'], ResultsFolder, PlotProps)
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Figure 5: heritability and shared environment vs band.
% Two stacked line panels (top = h^2, bottom = c^2); one line per state.

for PowerIdx = 1:numel(PowerTypes)
    PT = PowerTypes{PowerIdx};
    H2 = ACEResults.(PT).H2;   % nStates x nBands
    C2 = ACEResults.(PT).C2;

    figure('Units','centimeters','Position',[0 0 14 14])

    Panels = {'Heritability  h^2 = 2(r_{MZ} - r_{DZ})', ...
              'Shared environment  c^2 = r_{MZ} - h^2'};
    Data   = {H2, C2};
    for PanelIdx = 1:2
        subplot(2, 1, PanelIdx); hold on
        for StateIdx = 1:nStates
            plot(1:nBands, Data{PanelIdx}(StateIdx, :), '-o', ...
                'Color', StateColors.(States{StateIdx}), ...
                'MarkerFaceColor', StateColors.(States{StateIdx}), ...
                'LineWidth', 1.5, 'DisplayName', States{StateIdx})
        end
        yline(0, 'k:', 'HandleVisibility', 'off')
        xticks(1:nBands); xticklabels(BandLabels)
        xlim([.5 nBands+.5]); xlabel('Band')
        ylabel(ternary(PanelIdx==1, 'h^2', 'c^2'))
        title(Panels{PanelIdx})
        legend('Location', 'eastoutside')
        chART.set_axis_properties(PlotProps)
    end
    sgtitle(['Markovic Fig 5 -- ', PowerLabels{PowerIdx}])
    chART.save_figure(['Fig5_ACE_', PT, '.png'], ResultsFolder, PlotProps)
end


fprintf('\nAll Markovic-replication figures saved to: %s\n', ResultsFolder);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Local helpers

function out = ternary(cond, a, b)
if cond; out = a; else; out = b; end
end
