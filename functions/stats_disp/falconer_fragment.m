function [S, ACE] = falconer_fragment(rMZ, rDZ)
% Compute and format the Falconer ACE decomposition from twin
% correlations. Returns a fragment string and the [A C E] vector.
% Values are clipped to [0,1] for percent reporting (raw values can fall
% outside if rMZ < rDZ or > 2*rDZ).
%
% Heritability h^2 = 2 * (rMZ - rDZ)
% Shared env C    = 2 * rDZ - rMZ
% Non-shared E    = 1 - rMZ

arguments
    rMZ (1,1) double
    rDZ (1,1) double
end

A = 2 * (rMZ - rDZ);
C = 2 * rDZ - rMZ;
E = 1 - rMZ;
ACE = [A, C, E];

S = ['A = ', r_string(A), ' (', pct_string(max(0,min(1,A))), '), ', ...
     'C = ', r_string(C), ' (', pct_string(max(0,min(1,C))), '), ', ...
     'E = ', r_string(E), ' (', pct_string(max(0,min(1,E))), ')'];
end
