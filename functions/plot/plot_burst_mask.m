function plot_burst_mask(EEG, Bursts, BandLabels, Colors, YGap, PlotProps)
% Overlays already-detected bursts on an EEG trace, with one color per
% narrow band. Bands are matched via the Bursts.Band field.

for BandIdx = 1:numel(BandLabels)
    BandBursts = Bursts(strcmp({Bursts.Band}, BandLabels{BandIdx}));
    if isempty(BandBursts); continue; end

    Mask = cycy.utils.mask_bursts(EEG.data, BandBursts);
    PlotProps.Color.Generic = Colors(BandIdx, :);
    plot_eeg(Mask, EEG.srate, YGap, PlotProps)
end
