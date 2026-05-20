% Statistical analyses for twin iota peaks (no figures produced).
% Falconer's ACE model (heritability) for frequency, amplitude, bandwidth.
% Frequency agreement within 2 Hz tolerance.
% Inputs: TwinData.mat (from Analysis1_Twins)

clear
clc

Parameters = twinParameters();
CacheFolder = Parameters.Paths.Cache;

load(fullfile(CacheFolder, 'TwinData.mat'), 'MetadataStruct', 'PeriodicTopographies', 'StandardTopographies', 'LogTopographies')

MZRows = MetadataStruct.Twin1.Zygosity == 1;
MZ1 = MetadataStruct.Twin1(MZRows, :);
MZ2 = MetadataStruct.Twin2(MZRows, :);
DZRows = MetadataStruct.Twin1.Zygosity == 2;
DZ1 = MetadataStruct.Twin1(DZRows, :);
DZ2 = MetadataStruct.Twin2(DZRows, :);
ZygIdxs = {MZRows, DZRows};

Measures      = {'R_PeakFrequency_Iota', 'R_PeakAmplitude_Iota', 'R_PeakBandwidth_Iota'};
MeasureTitles = {'Frequency', 'Amplitude', 'Bandwidth'};


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Falconer's ACE model

for MeasureIdx = 1:numel(Measures)
    disp(['--- ', MeasureTitles{MeasureIdx}, ' ---'])
    falconers(MZ1.(Measures{MeasureIdx}), MZ2.(Measures{MeasureIdx}), ...
        DZ1.(Measures{MeasureIdx}), DZ2.(Measures{MeasureIdx}));
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% Frequency agreement within 2 Hz

disp('--- Frequency within 2 Hz ---')
report_within_range(MZ1.R_PeakFrequency_Iota, MZ2.R_PeakFrequency_Iota, 'R_PeakFrequency_Iota', 2, 'MZ');
report_within_range(DZ1.R_PeakFrequency_Iota, DZ2.R_PeakFrequency_Iota, 'R_PeakFrequency_Iota', 2, 'DZ');




%% Topography correlations


[MZR, DZR, OtherR] = corr_twins(StandardTopographies, 5, 5, ZygIdxs);

section_header('Topography correlations: between-group differences')
GroupData    = {MZR(:), DZR(:), OtherR(:)};
GroupLabels  = {'MZ', 'DZ', 'Other'};
GroupPhrases = { ...
    'The topographies of monozygotic twin pairs were correlated by', ...
    'The topographies of dizygotic twin pairs were correlated by', ...
    'The topographies of unrelated pairs were correlated by'};

for kk = 1:numel(GroupData)
    X = GroupData{kk};
    X = X(~isnan(X));
    fprintf('  %s %s (N = %s).\n', ...
        GroupPhrases{kk}, mean_sd_string(mean(X), std(X)), n_string(numel(X)));
end

PairStats = pairwise_unpaired_ttests(GroupData, Parameters.Stats);
for ii = 1:numel(GroupData)-1
    for jj = ii+1:numel(GroupData)
        d = cohenD(GroupData{ii}, GroupData{jj}, false);
        fprintf('  %s vs %s: %s, d = %s (N = %s vs %s)\n', ...
            GroupLabels{ii}, GroupLabels{jj}, ...
            ttest_fragment(PairStats.t(ii, jj), PairStats.p(ii, jj)), ...
            d_string(d), ...
            n_string(sum(~isnan(GroupData{ii}))), ...
            n_string(sum(~isnan(GroupData{jj}))));
    end
end

function [MZR, DZR, OtherR] = corr_twins(Topo, SessionIdx, BandIdx, ZygIdxs)

nPairs = size(Topo, 1);
R = nan(nPairs);
ROthers = nan(nPairs);


for Twin1Idx = 1:nPairs
    for Twin2Idx = 1:nPairs
        Data1 = squeeze(Topo(Twin1Idx, 1, :, SessionIdx, BandIdx));
        Data2 = squeeze(Topo(Twin2Idx, 2, :, SessionIdx, BandIdx));
        % Data1 = zscore_nan(Data1);
        % Data2 = zscore_nan(Data2);
        R(Twin1Idx, Twin2Idx) = corr(Data1,  Data2, 'Rows','complete');

        if Twin2Idx > Twin1Idx
            Data3 = squeeze(Topo(Twin2Idx, 1, :, SessionIdx, BandIdx));
            % Data3 = zscore_nan(Data3);
            ROthers(Twin1Idx, Twin2Idx) = corr(Data1, Data3, 'Rows','complete');
        elseif Twin2Idx < Twin1Idx
            Data3 = squeeze(Topo(Twin1Idx, 2, :, SessionIdx, BandIdx));
            % Data3 = zscore_nan(Data3);
            ROthers(Twin1Idx, Twin2Idx) = corr(Data2, ...
                Data3, 'Rows','complete');

        end
    end
end

TwinR = R(logical(eye(size(R))));
MZR = TwinR(ZygIdxs{1});
DZR = TwinR(ZygIdxs{2});
OtherR = [R(~logical(eye(size(R))));  ROthers(~logical(eye(size(R))))];

end

function zData = zscore_nan(Data)

Mean = mean(Data, 'omitnan');
Std = std(Data, 'omitnan');
zData = (Data-Mean)./Std;

end