function [X_norm, Y_norm, Z_norm] = normalize_chanlocs(X, Y, Z, XRefs, YRefs, ZRefs)
% This function normalizes EEG channels so that the X axis (inion, nasion)
% are between -1 and 1; that the Y axis (left and right channels above ears) are -1 and 1;
% and the z axis (channel above ear to Cz) are between 0 and 1


% X axis (based on nasion-inion, i.e. Nas and Oz)
X_norm = scale_vector(X, -1, 1, XRefs(1), XRefs(2));

% Y axis (based on temporal channels)
Y_norm = scale_vector(Y, -1, 1, YRefs(1), YRefs(2));

% z axis (based on channel above ear and Cz)
Z_norm = scale_vector(Z, 0, 1, ZRefs(1), ZRefs(2));


end

function V_transformed = scale_vector(V, Min, Max, MinIndex, MaxIndex)

scale = (Max - Min) / (V(MaxIndex) - V(MinIndex));
offset = Min - scale * V(MinIndex);
V_transformed = scale * V + offset;
end