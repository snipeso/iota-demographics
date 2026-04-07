function Colors = select_band_colors(BandLabels)

ColorStruct = struct();
ColorStruct.Delta = chART.color_picker(1, '', 'blue');
ColorStruct.Theta = chART.color_picker(1, '', 'orange');
ColorStruct.Alpha = chART.color_picker(1, '', 'brown');
ColorStruct.Sigma = chART.color_picker(1, '', 'teal');
ColorStruct.Beta = chART.color_picker(1, '', 'olive');
ColorStruct.Iota = chART.color_picker(1, '', 'pink');

PossibleColors = fieldnames(ColorStruct);

if any(~ismember(BandLabels, PossibleColors))
    error('missing color')
end

Colors = [];

for BandIdx  = 1:numel(BandLabels)
Colors = cat(1, Colors, ColorStruct.(BandLabels{BandIdx}));
end