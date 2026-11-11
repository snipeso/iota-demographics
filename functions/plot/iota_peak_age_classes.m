function [IotaClass, ClassLabels, AgeBins] = iota_peak_age_classes(Metadata, Stage)
% Classify the iota peaks plotted in Supplementary Figure 1.2D.

ClassLabels = {'Harmonic', 'No peak', '< 0.1 pp', '0.1-0.3 pp', '> 0.3 pp'};
AgeBins = [0 12 20 30 55 70.1];
IotaThresholds = [-inf, -1, 0.1, 0.3, inf];
HarmonicRange = 2;

IotaAmplitude = Metadata.([Stage, '_Amplitude_Iota']);
IotaAmplitude(isnan(IotaAmplitude)) = -2;
IotaClass = 1 + discretize(IotaAmplitude, IotaThresholds);

IotaFrequency = Metadata.([Stage, '_Frequency_Iota']);
LowerFrequency = Metadata.([Stage, '_Frequency_Lower']);
LowerAmplitude = Metadata.([Stage, '_Amplitude_Lower']);
IsHarmonic = ...
    (abs(2*LowerFrequency - IotaFrequency) <= HarmonicRange | ...
    abs(3*LowerFrequency - IotaFrequency) <= HarmonicRange) & ...
    LowerAmplitude >= IotaAmplitude;
IotaClass(IsHarmonic) = 1;
end
