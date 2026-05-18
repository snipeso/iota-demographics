function S = mean_sd_string(Mean, SD, Decimals)
% Format mean and SD as "M.MM \xb1 S.SS". Decimals defaults to 2.

arguments
    Mean (1,1) double
    SD (1,1) double
    Decimals (1,1) double = 2
end

fmt = ['%.', num2str(Decimals), 'f'];
S = [num2str(Mean, fmt), ' \pm ', num2str(SD, fmt)];
end
