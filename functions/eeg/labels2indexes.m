function Indexes = labels2indexes(Labels, Chanlocs)
% Indexes = labels2indexes(Labels, Chanlocs)
%
% function for converting from labels to indexes.
%
% From iota-neurophys by Sophia Snipes, 2024


ChanLabels = string({Chanlocs.labels});
Labels = string(Labels);

% handles exception of Cz, which for some stupid reason I saved as Cz.
Labels(strcmp(Labels, '129')) = 'CZ';

StringLabels = {'EOG', 'F', 'C3', 'C4', 'P', 'EAR', 'O', 'EMG'};

if any(contains(ChanLabels, StringLabels)) % for sven's data
Labels(strcmp(Labels, '1')) = 'EOG_R2';
Labels(strcmp(Labels, '9')) = 'FP2';
Labels(strcmp(Labels, '22')) = 'FP1';
Labels(strcmp(Labels, '24')) = 'F3';
Labels(strcmp(Labels, '32')) = 'EOG_L1';
Labels(strcmp(Labels, '36')) = 'C3';
Labels(strcmp(Labels, '49')) = 'EAR_R';
Labels(strcmp(Labels, '56')) = 'EAR_L';
Labels(strcmp(Labels, '52')) = 'P3';
Labels(strcmp(Labels, '70')) = 'O1';
Labels(strcmp(Labels, '83')) = 'O2';
Labels(strcmp(Labels, '92')) = 'P4';
Labels(strcmp(Labels, '104')) = 'C4';
Labels(strcmp(Labels, '107')) = 'EMG2';
Labels(strcmp(Labels, '113')) = 'EMG1';
Labels(strcmp(Labels, '124')) = 'F4';
Labels(strcmp(Labels, '125')) = 'EOG_R1';
Labels(strcmp(Labels, '128')) = 'EOG_L2';
end

% and all the labels that sven gave normal names to -.-



[Members, Indexes] = ismember(Labels, ChanLabels);

Members = Members(:)';
Labels = Labels';

Indexes(Indexes == 0) = [];

if any(not(Members))
    warning(strjoin([ 'Chan ', Labels(not(Members))', ' not present in the chanlocs']))
end


