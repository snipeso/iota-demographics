function [ActualArtefacts, AllArtefacts, ArtefactLabels] = specparam_artefact_detection( ...
    Exponents, Offsets,  Errors, RSquared, ParametersFOOOF)
% [ActualArtefacts, AllArtefacts, ArtefactLabels] = specparam_artefact_detection(Exponents, Offsets, Errors, RSquared, ParametersFOOOF) - Detects artifacts based on FOOOF/specparam output
%
% DESCRIPTION: Identifies artifacts in EEG data based on spectral parameterization
% results. Uses FOOOF-derived exponents, offsets, errors, and R-squared values
% to detect spectral anomalies indicating artifact contamination.
%
% INPUTS:
%   Exponents - matrix, aperiodic slope estimates from FOOOF [channels x epochs]
%   Offsets - matrix, aperiodic intercept estimates from FOOOF [channels x epochs]
%   Errors - matrix, FOOOF model fitting errors [channels x epochs]
%   RSquared - matrix, FOOOF model fit quality (R²) [channels x epochs]
%   ParametersFOOOF - struct, FOOOF parameter thresholds for artifact detection
%
% OUTPUTS:
%   ActualArtefacts - logical matrix, final artifact decisions [channels x epochs]
%   AllArtefacts - cell array, individual artifact types detected
%   ArtefactLabels - cell array, names of artifact detection methods
%
% from episl-preprocessing, by Sophia Snipes, 2025

BadExponents = oscip.utils.exclude_range(Exponents, ParametersFOOOF.RangeExponents);
BadOffsets = oscip.utils.exclude_range(Offsets, ParametersFOOOF.RangeOffsets);
BadR = oscip.utils.exclude_range(RSquared, [ParametersFOOOF.MinRSquared, nan]);
BadError = oscip.utils.exclude_range(Errors, [nan, ParametersFOOOF.MaxError]);

ActualArtefacts = BadExponents | BadOffsets | BadR | BadError;

ExponentOutliers = oscip.detect.outlier_exponents(Exponents, ParametersFOOOF.ExponentVarianceThreshold, ActualArtefacts); % outliers once already removed artefacts
ActualArtefacts = ActualArtefacts | ExponentOutliers;

CorrelationOutliers = oscip.detect.uncorrelated_exponents_from_offsets(Offsets, Exponents, ParametersFOOOF.zResidualThreshold, ActualArtefacts);
ActualArtefacts = ActualArtefacts | CorrelationOutliers;

AllArtefacts = {BadExponents, BadOffsets, BadR, BadError, ExponentOutliers, CorrelationOutliers};
ArtefactLabels = {'Exponents', 'Offsets', 'R', 'Error', 'ExpOutliers', 'CorrOutliers'};
