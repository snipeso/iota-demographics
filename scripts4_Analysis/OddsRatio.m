
% MetadataTemp = Metadata(strcmp(Metadata.Group, 'HC'), :);
MetadataTemp = Metadata;
[MetadataPatients, MetadataControls] = match_participants(MetadataTemp, strcmp(MetadataTemp.Sex, 'f'));
% [MetadataPatients, MetadataControls] = match_participants(MetadataTemp, strcmp(MetadataTemp.Group, 'ADHD'));
% [MetadataPatients, MetadataControls] = match_participants(MetadataTemp, strcmp(MetadataTemp.Group, 'insomnia'));

a = nnz(~isnan(MetadataPatients.R_PeakFrequency_Iota)); b = nnz(isnan(MetadataPatients.R_PeakFrequency_Iota));
c = nnz(~isnan(MetadataControls.R_PeakFrequency_Iota)); d = nnz(isnan(MetadataControls.R_PeakFrequency_Iota));

OR = (a / b) / (c / d);  % or: (a*d)/(b*c)

SE_logOR = sqrt(1/a + 1/b + 1/c + 1/d);
logOR = log(OR);

CI_low = exp(logOR - 1.96 * SE_logOR);
CI_high = exp(logOR + 1.96 * SE_logOR);

fprintf('OR = %.2f, 95%% CI = [%.2f, %.2f]\n', OR, CI_low, CI_high);