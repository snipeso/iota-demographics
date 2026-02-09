clear
clc
close all

load('E:\Sleep\Processed\QuickOscip_thresholds\BMSSL\P097_BMSSL_Session2.mat')



% TODO:
% set all large body movements to outrageous values, so that it becomes its
% own cluster (wake1)

%%

N = 3;
N=3;

data = permute(PeriodicPeaks, [2 1 3]); % t x ch x 3
data = cat(3, data, Slopes', Intercepts');
nEpochs = size(data, 1);
T = 1:nEpochs; % vector of which time points are which
Ch = 1:size(data, 2);
Artefacts = isnan(squeeze(data(:, :, 1)));
Artefacts2 = sprep.utils.remove_channel_or_window(Artefacts, 0);
BadCh = all(Artefacts2);
BadEpochs = all(Artefacts2, 2);

data(:, BadCh, :) = []; % remove bad channels
data(BadEpochs, :, :) = [];
T(BadEpochs) = [];
Ch(BadCh) = [];

X = reshape(data, size(data, 1), []);
X = zscore(X);  % normalize


[idx_full, ~] = kmeans(X, N, 'Replicates', 10);

%%


[coeff, score, ~, ~, explained] = pca(X);
% Keep 95% of variance
k = find(cumsum(explained) >= 95, 1);
X_pca = score(:, 1:k);

[idx_pca, ~] = kmeans(X_pca, N, 'Replicates', 10);


silhouette(X, idx_full);  % Or use X_pca and idx_pca
title('Silhouette Plot - Clustering Confidence');

s = silhouette(X, idx_full);
meanSilhouette = mean(s);  % Summary metric


%%

% Get cluster centroids manually
[~, C] = kmeans(X, N, 'Replicates', 10);

% Compute distances to all centroids
D = pdist2(X, C);  % size: [2500 x N]

% For each point:
assignedDist = D(sub2ind(size(D), (1:size(D,1))', idx_full));  % distance to assigned centroid

% Sort distances and get second-smallest per row
sortedD = sort(D, 2);
secondBestDist = sortedD(:, 2);

% Confidence = separation between best and second-best
confidenceScore = (secondBestDist - assignedDist) ./ secondBestDist;  % higher = better


plot(confidenceScore);
title('Clustering Confidence Score Over Time');
xlabel('Time Point'); ylabel('Relative Separation (0–1)');


%%

[coeff, score] = pca(X);  % even if not used for clustering
figure
gscatter(score(:,1), score(:,2), idx_full);
title('Cluster Visualization (First 2 PCs)');
xlabel('PC 1'); ylabel('PC 2');


%% 

plot(idx_full);
title('Cluster Assignment Over Time');
xlabel('Time Point'); ylabel('Cluster Label');


%%

similarity = 1 ./ (D + 1e-6);  % avoid div-by-zero
hypnodensity = similarity ./ sum(similarity, 2);  % normalize rows

figure;
area(hypnodensity, 'LineStyle', 'none');  % stacked plot
colormap(parula(N));
xlabel('Time'); ylabel('Cluster Probability');
title('Hypnodensity Plot (Cluster Probabilities Over Time)');
legend("Cluster " + (1:N), 'Location', 'eastoutside');





%%

% Create confusion matrix
confmat = confusionmat(true_labels, pred_labels);

% Find optimal matching (maximize total matches)
cost = max(confmat(:)) - confmat;  % convert to minimization
[assignment, ~] = matchpairs(cost, 0);  % [true_label, pred_label]

% Apply the mapping
mapped_pred_labels = zeros(size(pred_labels));
for i = 1:size(assignment, 1)
    mapped_pred_labels(pred_labels == assignment(i, 2)) = assignment(i, 1);
end

accuracy = mean(mapped_pred_labels == true_labels);
fprintf('Overall Accuracy: %.2f%%\n', accuracy * 100);

kappa = confusionmatStats(true_labels, mapped_pred_labels);
fprintf("Cohen's Kappa: %.3f\n", kappa.kappa);

confusionchart(true_labels, mapped_pred_labels);
title('Confusion Matrix (Mapped Clusters)');


function stats = confusionmatStats(group,grouphat)
% Confusion matrix and kappa statistics
[confMat,~] = confusionmat(group,grouphat);
N = sum(confMat(:));
po = trace(confMat)/N;
rowsum = sum(confMat,2);
colsum = sum(confMat,1);
pe = sum(rowsum .* colsum) / N^2;
kappa = (po - pe) / (1 - pe);
stats.kappa = kappa;
stats.confusionMat = confMat;
end



