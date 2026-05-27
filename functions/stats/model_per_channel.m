function Models = model_per_channel(Metadata, Topography, Formula)
% Fit an LME on every channel of a topography matrix.
%
% Topography is (nRecordings, nChannels), indexed by Metadata.RecordingIndex.
% The formula must use 'Data' as the response variable; that column is
% (re)written with the per-channel topography values before each fit.
%
% Returns a 1 x nChannels cell array of LinearMixedModel objects.

Response = strtrim(extractBefore(Formula, '~'));
assert(strcmp(Response, 'Data'), ...
    'model_per_channel: formula response must be ''Data'' (got ''%s'').', Response);

nChannels = size(Topography, 2);
Models = cell(1, nChannels);
for ChannelIdx = 1:nChannels
    Metadata.Data = Topography(Metadata.RecordingIndex, ChannelIdx);
    Models{ChannelIdx} = fitlme(Metadata, Formula);
end
end
