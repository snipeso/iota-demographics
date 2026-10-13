function test_parameterize_transitions()
% Direction classification must survive rejection without leaking timings.
Time = (-5:0.1:5)';
Increasing = 1 + 1 ./ (1 + 10.^(-Time));
Decreasing = flip(Increasing);
Matrix = nan(4, 1, numel(Time));
Matrix(1, 1, :) = Increasing;
Matrix(2, 1, :) = Decreasing;
Matrix(4, 1, :) = 0; % a flat model has no usable direction

[Into, IntoModels] = parameterize_transitions(Matrix, Matrix, Time, inf, 'increase');
[Outof, OutofModels] = parameterize_transitions(Matrix, Matrix, Time, inf, 'decrease');
assert(isequal(size(Into), [4 1 6]))
assert(isequal(Into(1:2, 1, 6), [1; 0]))
assert(isequal(Outof(1:2, 1, 6), [0; 1]))
assert(all(isnan(Into(3:4, 1, 6))))
assert(all(isnan(Outof(3:4, 1, 6))))
assert(all(isfinite(Into(1, 1, 1:5)), 'all'))
assert(all(isnan(Into(2, 1, 1:5)), 'all'))
assert(all(isnan(Outof(1, 1, 1:5)), 'all'))
assert(all(isfinite(Outof(2, 1, 1:5)), 'all'))
assert(all(isnan(IntoModels(2, 1, :)), 'all'))
assert(all(isnan(OutofModels(1, 1, :)), 'all'))

% Rejected fits are unknown, rather than classified as incorrect.
Rejected = parameterize_transitions(Matrix, Matrix, Time, -1, 'increase');
assert(all(isnan(Rejected), 'all'))
Unrestricted = parameterize_transitions(Matrix, Matrix, Time);
assert(all(isnan(Unrestricted(:, :, 6)), 'all'))
assert(all(isfinite(Unrestricted(1:2, 1, 1:5)), 'all'))
end
