function Labels = indexes2labels(Indexes, Chanlocs)
% Converts position indices in a Chanlocs array to the numeric channel
% labels that labels2indexes accepts as input. Mirrors labels2indexes
% special-case handling for renamed channels.

Indexes = Indexes(:)';
Indexes = Indexes(~isnan(Indexes) & Indexes > 0);

ChanLabels = string({Chanlocs.labels});
Labels = ChanLabels(Indexes);

StringLabels = {'EOG', 'F', 'C3', 'C4', 'P', 'EAR', 'O', 'EMG'};
if any(contains(ChanLabels, StringLabels))
    Labels(strcmp(Labels, 'EOG_R2')) = '1';
    Labels(strcmp(Labels, 'FP2'))   = '9';
    Labels(strcmp(Labels, 'FP1'))   = '22';
    Labels(strcmp(Labels, 'F3'))    = '24';
    Labels(strcmp(Labels, 'EOG_L1')) = '32';
    Labels(strcmp(Labels, 'C3'))    = '36';
    Labels(strcmp(Labels, 'EAR_R')) = '49';
    Labels(strcmp(Labels, 'EAR_L')) = '56';
    Labels(strcmp(Labels, 'P3'))    = '52';
    Labels(strcmp(Labels, 'O1'))    = '70';
    Labels(strcmp(Labels, 'O2'))    = '83';
    Labels(strcmp(Labels, 'P4'))    = '92';
    Labels(strcmp(Labels, 'C4'))    = '104';
    Labels(strcmp(Labels, 'EMG2'))  = '107';
    Labels(strcmp(Labels, 'EMG1'))  = '113';
    Labels(strcmp(Labels, 'F4'))    = '124';
    Labels(strcmp(Labels, 'EOG_R1')) = '125';
    Labels(strcmp(Labels, 'EOG_L2')) = '128';
end


Labels(strcmp(Labels, 'CZ')) = '129';

Labels = str2double(Labels);
