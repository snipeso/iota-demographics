function Scores = select_bouts_by_length(Scores, MinLength, MaxLength)
arguments
    Scores
    MinLength = 1; % in epochs
    MaxLength = inf;
end

[Starts, Ends] = sprep.utils.data2windows(Scores);

Durations = Ends - (Starts-1);

Starts(Durations<MinLength | Durations > MaxLength) = [];
Ends(Durations<MinLength | Durations > MaxLength) = [];

Scores = sprep.utils.windows2data(Starts, Ends, numel(Scores));