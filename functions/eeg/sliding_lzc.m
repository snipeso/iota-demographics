function lzc_vals = sliding_lzc(signal, window_size, step_size)
    % signal: binary vector (e.g., 0s and 1s)
    % window_size: number of samples in each window
    % step_size: how many samples to slide each time
    % lzc_vals: vector of LZC values for each window

    N = length(signal);
    num_windows = floor((N - window_size) / step_size) + 1;
    lzc_vals = zeros(1, num_windows);

    for i = 1:num_windows
        start_idx = (i - 1) * step_size + 1;
        end_idx = start_idx + window_size - 1;
        window = signal(start_idx:end_idx);
        lzc_vals(i) = lempel_ziv_complexity(window); % from earlier
    end
end



function c = lempel_ziv_complexity(seq)
    % Input: seq - binary vector (e.g., [0 1 0 0 1 1])
    % Output: c - Lempel-Ziv Complexity

    if ischar(seq)
        seq = seq - '0'; % Convert string to numeric vector
    end

    n = length(seq);
    c = 1; % Complexity counter
    i = 1; % Current position
    k = 1; % Length of current substring
    l = 1; % Position to compare with

    while true
        if i + k - 1 > n
            break;
        end

        match = false;
        for j = l:i
            if j + k - 1 > n
                break;
            end
            if isequal(seq(i:i+k-1), seq(j:j+k-1))
                match = true;
                break;
            end
        end

        if ~match
            c = c + 1;
            l = i + 1;
            i = l;
            k = 1;
        else
            k = k + 1;
            if i + k - 1 > n
                c = c + 1;
                break;
            end
        end
    end
end
