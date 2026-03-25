function test_plot_timecourse_comparison()
Parameters = commonParameters();
StatsP = Parameters.Stats;
PlotProps = Parameters.PlotProps.Manuscript;

Time = -2:2;
nParticipants = 8;
nBands = 2;
nTime = numel(Time);

Data1 = zeros(nParticipants, nBands, nTime);
Data2 = zeros(nParticipants, nBands, nTime);

for ParticipantIdx = 1:nParticipants
    Data1(ParticipantIdx, 1, :) = [0 0 0 0 0] + ParticipantIdx/100;
    Data1(ParticipantIdx, 2, :) = [0 1 1 1 0] + ParticipantIdx/100;
    Data2(ParticipantIdx, 1, :) = [0 0 0 0 0] + 1 + ParticipantIdx/100;
    Data2(ParticipantIdx, 2, :) = [0 2 2 2 0] + 1 + ParticipantIdx/100;
end

Colors = chART.color_picker([2, 2]);
BandLabels = {'Beta', 'Iota'};
DatasetLabels = {'Narrowband', 'Broadband'};

FigureHandle = figure('Visible', 'off');
Stats = plot_timecourse_comparison(Data1, Data2, Time, Colors, 1, PlotProps, StatsP, BandLabels, DatasetLabels);
close(FigureHandle)

assert(isfield(Stats, 'Within1'))
assert(isfield(Stats, 'Within2'))
assert(isfield(Stats, 'Between'))
assert(isequal(size(Stats.Between.p), [nBands nTime]))
assert(isequal(Stats.BandLabels, BandLabels))
assert(isequal(Stats.DatasetLabels, DatasetLabels))
assert(any(Stats.Within1.sig(:)))
assert(any(Stats.Between.sig(:)))
end
