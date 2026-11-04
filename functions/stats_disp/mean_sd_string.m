function S = mean_sd_string(Mean, SD, Decimals)
% Format mean and SD with a plus-minus symbol. Decimals defaults to 2.

arguments
    Mean (1,1) double
    SD (1,1) double
    Decimals (1,1) double = 2
end

fmt = ['%.', num2str(Decimals), 'f'];
S = [num2str(Mean, fmt), ' ', char(177), ' ', num2str(SD, fmt)];
end
