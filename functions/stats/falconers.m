function falconers(MZ1, MZ2, DZ1, DZ2)


rMZ = corr(MZ1, MZ2, 'Rows', 'pairwise');   % identical twins
rDZ = corr(DZ1, DZ2,  'Rows', 'pairwise');   % fraternal twins

A = 2*(rMZ - rDZ);
C = 2*rDZ - rMZ;
E = 1 - rMZ;

fprintf('Twin correlations:\n');
fprintf('  rMZ = %.2f, rDZ = %.2f\n\n', rMZ, rDZ);

fprintf('Estimated variance components (Falconer ACE):\n');
fprintf('  Additive genetic (A, h^2): %.2f (%.1f%%)\n', A, 100*A);
fprintf('  Shared environment (C):   %.2f (%.1f%%)\n', C, 100*C);
fprintf('  Non-shared env. (E):      %.2f (%.1f%%)\n\n', E, 100*E);

fprintf('Interpretation:\n');
fprintf('  Approximately %.0f%% of the phenotypic variance is attributable to additive genetic factors,\n', 100*A);
fprintf('  %.0f%% to shared environmental influences, and %.0f%% to non-shared environmental factors (including measurement error).\n', 100*C, 100*E);