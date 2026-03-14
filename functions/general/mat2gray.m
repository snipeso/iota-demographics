function B = mat2gray(A, range)
%MAT2GRAY Scale numeric data into the [0, 1] interval.
%   B = MAT2GRAY(A) rescales A using its minimum and maximum values.
%   B = MAT2GRAY(A, [LOW HIGH]) rescales A using the supplied range.
%   Values outside the range are clipped to 0 or 1.

if isempty(A)
    B = A;
    return
end

if nargin < 2 || isempty(range)
    validValues = A(~isnan(A));
    if isempty(validValues)
        B = nan(size(A));
        return
    end
    range = [min(validValues(:)), max(validValues(:))];
end

if numel(range) ~= 2
    error('mat2gray:InvalidRange', 'Range must be a two-element vector.')
end

low = range(1);
high = range(2);

if any(isnan([low, high]))
    B = nan(size(A));
    return
end

if high < low
    error("mat2gray:InvalidRange", "Range must satisfy range(2) >= range(1).")
end

if high == low
    B = double(A > high);
    B(isnan(A)) = NaN;
    return
end

B = (double(A) - low) ./ (high - low);
B = min(max(B, 0), 1);
B(isnan(A)) = NaN;
end
