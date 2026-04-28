% Statistical analyses for twin iota peaks (no figures produced).
% Falconer's ACE model (heritability) for frequency, amplitude, bandwidth.
% Frequency agreement within 2 Hz tolerance.
% Inputs: TwinData.mat (from Analysis1_Twins)

clear
clc

Parameters = twinParameters();
Source     = Parameters.Paths.results;

load(fullfile(Source, 'TwinData.mat'), 'MZ1', 'MZ2', 'DZ1', 'DZ2')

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
