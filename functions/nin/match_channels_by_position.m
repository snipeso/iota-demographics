function [matchIndices, distances] = match_channels_by_position(coord256, coord128)
% match_channels_by_position - Find closest channels from coord256 for each channel in coord128
%
% Inputs:
%   coord256 - N x 3 array of 3D coordinates (source, e.g., 256-net)
%   coord128 - M x 3 array of 3D coordinates (target, e.g., 128-net)
%
% Outputs:
%   matchIndices - M x 1 indices into coord256 that best match coord128
%   distances    - M x 1 distances from each coord128 to its best match in coord256

    M = size(coord128, 1);
    matchIndices = zeros(M, 1);
    distances = zeros(M, 1);

    for i = 1:M
        diffs = coord256 - coord128(i, :);        % Nx3
        dists = sqrt(sum(diffs.^2, 2));           % Euclidean distance
        [distances(i), matchIndices(i)] = min(dists);
    end
end