function [Metadata, MetadataUnique, Metadata1, Metadata2] = adjust_metadata(Metadata, RemoveNonExisting, SplitBandwidthValue, PreferSession2, SplitSessions)

if nargin < 3 || isempty(SplitBandwidthValue); SplitBandwidthValue = 6; end
if nargin < 4 || isempty(PreferSession2); PreferSession2 = true; end
if nargin < 5 || isempty(SplitSessions); SplitSessions = 'Sessions'; end

Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};

Metadata.Bandwidth = double(Metadata.R_PeakBandwidth_Iota > SplitBandwidthValue);
Metadata.Bandwidth(isnan(Metadata.R_PeakFrequency_Iota)) = nan;

if RemoveNonExisting
    Metadata(~Metadata.Exists, :) = [];
end

BandwidthLabels = repmat({'Narrow'}, size(Metadata, 1), 1);
BandwidthLabels(Metadata.Bandwidth==1) = {'Broad'};
Metadata.BandwidthLabels = BandwidthLabels;

MetadataUnique = unique_metadata(Metadata, 'Participant', false, PreferSession2);

switch SplitSessions
    case 'Sessions'
        [Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);
    case 'Bandwidth'
        [Metadata1, Metadata2] = match_participants(MetadataUnique, ~MetadataUnique.Bandwidth, false, 1);
    otherwise
        Metadata1 = [];
        Metadata2 = [];
end
