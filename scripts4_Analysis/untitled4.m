% function 

clc
% Trans = squeeze(mean(TransitionsOutofREM(:, 3, :), 1, 'omitnan'));
Trans = squeeze(TransitionsOutofREM(:, 3, :));
Trans = -Trans(find(~isnan(Trans), 1, 'first'), :);

% End = Trans(end);
% Trans = Trans(1)*ones(1, numel(TransitionTime));
% Trans(10:end) = End;
% X = zscore(TransitionTime);
X = TransitionTime/60;
[param,stat]= oscip.external.sigm_fit(X,  Trans);

Trend = stat.ypred;
close all
figure
plot(TransitionTime, Trans, 'LineWidth',2)
hold on
plot(TransitionTime, Trend, ':', 'LineWidth',2)