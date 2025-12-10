function [D, N] = cohenD(Data1, Data2, isPaired)
% Data has to be a P x Whatever matrix, and the output will be a 1 x
% Whatever array.
%COHEND Compute Cohen's d for paired or independent samples
%   d = cohenD(Data1, Data2, isPaired)
%   - Data1, Data2: numeric vectors (can contain NaNs)
%   - isPaired: true for paired samples, false for independent
%
%   Returns:
%     Cohen's d, or NaN if not computable.
% Made with ChatGPT, checked by Sophia Snipes

arguments
    Data1
    Data2
    isPaired = false;
end

D = nan(1, size(Data1, 2));

if isPaired
N = D;
else
    N = nan(2,  size(Data1, 2));
end
for ChIdx = 1: size(Data1, 2)     
    [D(ChIdx), N(:, ChIdx)] =  single_channel_cohend(Data1(:, ChIdx), Data2(:, ChIdx), isPaired);
end
end


function [d, n] = single_channel_cohend(Data1, Data2, isPaired)

Data1 = Data1(:);
Data2 = Data2(:);

if isPaired
    % Remove any pairs with NaNs
    valid = ~isnan(Data1) & ~isnan(Data2);
    y = Data1(valid);
    x = Data2(valid);
    n = numel(y);

    if n < 2
        d = NaN;
        return;
    end

    % calculate cohen's d
    diffVals = y - x;
    d = mean(diffVals) / std(diffVals);

else

    % remove NaN values
    y = Data1(~isnan(Data1));
    x = Data2(~isnan(Data2));
    n1 = numel(y);
    n2 = numel(x);
    n = [n1, n2];

    if n1 < 2 || n2 < 2
        d = NaN;
        return;
    end

    % calculate cohen's d
    mean1 = mean(y);
    mean2 = mean(x);
    s1 = std(y);
    s2 = std(x);

    spooled = sqrt(((n1-1)*s1^2 + (n2-1)*s2^2) / (n1 + n2 - 2)); % Pooled standard deviation
    d = (mean1 - mean2) / spooled;
end
end
