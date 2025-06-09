function [Time, Scoring, Artefacts, Arousals] = convert_nin_scoring(scoring_orig, nChannels)


nEpochs = numel(scoring_orig.epochs);

Scoring = nan(1, nEpochs);

Scoring(strcmp('R', scoring_orig.epochs)) = 1;
Scoring(strcmp('W', scoring_orig.epochs)) = 0;
Scoring(strcmp('N1', scoring_orig.epochs)) = -1;
Scoring(strcmp('N2', scoring_orig.epochs)) = -2;
Scoring(strcmp('N3', scoring_orig.epochs)) = -3;

Arousals = scoring_orig.arousals;

Artefacts = zeros(nChannels, nEpochs);

Time = linspace(0, nEpochs*30/60/60, nEpochs);