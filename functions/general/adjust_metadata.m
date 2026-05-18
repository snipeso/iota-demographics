function [Metadata, MetadataUnique, Metadata1, Metadata2] = adjust_metadata(Metadata, RemoveNonExisting, SplitSessions, SplitBandwidthValue, MaxColumn, AgeLimit)
arguments
    Metadata
    RemoveNonExisting
    SplitSessions = '';
    SplitBandwidthValue = 6
    MaxColumn = 'TimeREM'
    AgeLimit = 0.5
end


Metadata = fix_nin_sessions(Metadata);

Metadata(strcmp(Metadata.Lab, 'Providence'), :) = [];

Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};

Columns = Metadata.Properties.VariableNames;

if any(ismember(Columns, 'R_PeakBandwidth_Iota'))
    Metadata.Bandwidth = double(Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue);
    Metadata.Bandwidth(isnan(Metadata.R_PeakFrequency_Iota)) = nan;

    BandwidthLabels = repmat({'Narrow'}, size(Metadata, 1), 1);
    BandwidthLabels(Metadata.Bandwidth==1) = {'Broad'};
    Metadata.BandwidthLabels = BandwidthLabels;
end

if RemoveNonExisting
    Metadata(~Metadata.Exists, :) = [];
end

MetadataUnique = unique_metadata(Metadata, 'Participant', false, MaxColumn);

switch SplitSessions
    case 'Sessions'
        [Metadata1, Metadata2] = match_sessions(Metadata, AgeLimit);
    case 'Bandwidth'
        [Metadata1, Metadata2] = match_participants(MetadataUnique, ~MetadataUnique.Bandwidth, false, 1);
 
    otherwise
        Metadata1 = [];
        Metadata2 = [];
end
