

MinChannels = 5;
MaxDiffFrequency = 0.5; % Hz
MaxDiffAmplitude = 1/2; % percent
PT = Peaks;
Peak = nan(1, 5);
PT = sortrows(PT, 'Amplitude', 'descend');

while isnan(Peak(1)) || ~isempty(PT)
    PT.NormAmplitude = mat2gray(PT.Amplitude, [0 1]);
    PeakCandidate = table2array(PT(1, {'Frequency', 'Amplitude', 'Bandwidth', 'Prominance', 'Channel'}));
    PT(1, :) = []; % remove highest peak from pool

    % check that there's peaks with the same frequency and close enough
    % amplitude
    PTClose = abs(PT.Frequency-PeakCandidate(1))<=MaxDiffFrequency & ...
        1-PT.NormAmplitude > MaxDiffAmplitude;

    if nnz(PTClose) >= MinChannels
        Peak = PeakCandidate;
    end

end