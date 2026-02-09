function [Time, Scoring, Artefacts] =  convert_smart_scoring(scoring_orig, nChannels)

nEpochs = numel(scoring_orig);

ScoringOrig = cell2mat(scoring_orig);
Scoring = ScoringOrig;
Scoring(ScoringOrig==1) = 0;
Scoring(ScoringOrig==0) = 1;

Artefacts = zeros(nChannels, nEpochs);

Time = linspace(0, nEpochs*30/60/60, nEpochs);