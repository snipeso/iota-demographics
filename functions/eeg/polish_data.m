function DataCells = polish_data(DataCells, Artefacts, RMChannels)

for DataTypeIdx = 1:numel(DataCells)
    Data = sprep.remove_artefacts(DataCells{DataTypeIdx}, Artefacts);
    Data(RMChannels, :, :) = [];
    Data = squeeze(mean(Data, 1, 'omitnan'));
    DataCells{DataTypeIdx}  = Data;
end
end
