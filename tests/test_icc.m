function test_icc()
% Sanity check on the external ICC.m used for the test-retest reliability in
% Stats2 (called as ICC(matrix, 'A-1', alpha)). Perfectly agreeing raters
% should give ICC ~ 1; strongly discordant raters much lower.

Agree = [1 1; 2 2; 3 3; 4 4; 5 5];
rAgree = ICC(Agree, 'A-1', 0.05);
assert(rAgree > 0.99)

Discord = [1 5; 2 1; 3 4; 4 2; 5 3];
rDiscord = ICC(Discord, 'A-1', 0.05);
assert(rDiscord < rAgree)
assert(rDiscord < 0.5)
end
