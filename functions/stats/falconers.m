function falconers(MZ1, MZ2, DZ1, DZ2)


rMZ = corr(MZ1, MZ2, 'Rows', 'pairwise');   % identical twins
rDZ = corr(DZ1, DZ2,  'Rows', 'pairwise');   % fraternal twins

A = 2*(rMZ - rDZ);
C = 2*rDZ - rMZ;
E = 1 - rMZ;

fprintf('Twin correlations:\n');
fprintf('  rMZ = %s, rDZ = %s\n\n', no_zero(rMZ), no_zero(rDZ));

fprintf('Estimated variance components (Falconer ACE):\n');
fprintf('  A = %s, C = %s, E = %s\n\n', no_zero(A), no_zero(C), no_zero(E));

fprintf('Interpretation:\n');
fprintf('  Approximately %.0f%% of the phenotypic variance is attributable to additive genetic factors,\n', 100*A);
fprintf('  %.0f%% to shared environmental influences, and %.0f%% to non-shared environmental factors (including measurement error).\n', 100*C, 100*E);

end

function S = no_zero(Value)
% Format to 2 decimals, dropping the leading zero (e.g. 0.83 -> .83, -0.02 -> -.02).
S = strrep(num2str(Value, '%.2f'), '0.', '.');
end