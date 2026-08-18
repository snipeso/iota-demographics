function Colors = select_band_colors(BandLabels, Size)
arguments
    BandLabels
    Size = 1;
end

ColorStruct = struct();
ColorStruct.Delta = chART.color_picker(Size, '', 'orange');
ColorStruct.Theta = chART.color_picker(Size, '', 'green');
ColorStruct.Alpha = chART.color_picker(Size, '', 'brown');
ColorStruct.Sigma = chART.color_picker(Size, '', 'blue');
ColorStruct.Beta = chART.color_picker(Size, '', 'yellow');
ColorStruct.Iota = chART.color_picker(Size, '', 'pink');

PossibleColors = fieldnames(ColorStruct);

if any(~ismember(BandLabels, PossibleColors))
    error('missing color')
end

Colors = [];

for BandIdx  = 1:numel(BandLabels)
    if all(Size == 1)
        Colors = cat(1, Colors, ColorStruct.(BandLabels{BandIdx}));
    else
        Colors = cat(3, Colors, ColorStruct.(BandLabels{BandIdx}));
    end
end