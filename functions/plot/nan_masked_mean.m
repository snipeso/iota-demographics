function MeanLine = nan_masked_mean(Data, SmoothEpochs, Threshold)
% Smooths and averages across rows, then masks timepoints where > Threshold
% fraction of rows are NaN.
arguments
Data 
SmoothEpochs = 10
Threshold = 0.7
end

MeanLine = movmean(mean(Data, 1, 'omitnan'), SmoothEpochs, 'omitnan');

error('Fix me! I smoothed earlier')
MeanLine(mean(isnan(Data), 1) > Threshold) = NaN;
end
