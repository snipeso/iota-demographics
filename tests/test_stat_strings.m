function test_stat_strings()
% Formatting primitives used throughout the reported statistics.

% num_string: signed, fixed decimals, no leading-zero stripping
assert(strcmp(num_string(-2.13), '-2.13'))
assert(strcmp(num_string(0.5), '0.50'))
assert(strcmp(num_string(3, 0), '3'))
assert(strcmp(num_string(NaN), 'NaN'))

% p_string: APA, leading zero stripped, "<.001" floor
assert(strcmp(p_string(0.0234), '.023'))
assert(strcmp(p_string(0.5), '.500'))
assert(strcmp(p_string(0.0005), '<.001'))
assert(strcmp(p_string(NaN), 'NaN'))

% p_relation_string: relation symbol included
assert(strcmp(p_relation_string(0.045), '= .045'))
assert(strcmp(p_relation_string(0.0005), '< .001'))

% d_string / r_string: strip leading zero when |x| < 1, keep sign
assert(strcmp(d_string(0.18), '.18'))
assert(strcmp(d_string(-1.51), '-1.51'))
assert(strcmp(d_string(-0.4), '-.40'))
assert(strcmp(r_string(0.628), '.63'))
assert(strcmp(r_string(-0.05), '-.05'))

% n_string: integer, rounds
assert(strcmp(n_string(491), '491'))
assert(strcmp(n_string(4.6), '5'))
assert(strcmp(n_string(NaN), 'NaN'))

% pct_string / mean_sd_string / ci_string
assert(strcmp(pct_string(0.25), '25%'))
assert(strcmp(pct_string(0.333, 1), '33.3%'))
assert(strcmp(mean_sd_string(2.5, 1.2), '2.50 +- 1.20'))
assert(strcmp(ci_string([0.45 0.95]), '[.45, .95]'))
end
