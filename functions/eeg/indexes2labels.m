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
    

end


% % reverse the special-case mapping from labels2indexes for Sven's data
% if any(ismember(ChanLabels, 'EOG_R2')) % CLAUDETODO: make it so that its checking for ANY string (except Cz), not just this one
%     Named2Num = {'EOG_R2', '1'; 'FP2', '9'; 'FP1', '22'; 'F3', '24'; ...
%         'EOG_L1', '32'; 'C3', '36'; 'EAR_R', '49'; 'EAR_L', '56'; ...
%         'P3', '52'; 'O1', '70'; 'O2', '83'; 'P4', '92'; ...
%         'C4', '104'; 'EMG2', '107'; 'EMG1', '113'; 'F4', '124'; ...
%         'EOG_R1', '125'; 'EOG_L2', '128'};
%     for MapIdx = 1:size(Named2Num, 1)
%         Labels(strcmp(Labels, Named2Num{MapIdx, 1})) = Named2Num{MapIdx, 2};
%     end
% end

Labels(strcmp(Labels, 'CZ')) = '129';

Labels = str2double(Labels);
