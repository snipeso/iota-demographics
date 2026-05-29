function [Metadata, MetadataUnique, Metadata1, Metadata2] = adjust_metadata(Metadata, RemoveNonExisting, SplitSessions, SplitBandwidthValue, MaxColumn, AgeLimit)
arguments
    Metadata
    RemoveNonExisting = false; % CLAUDETODO: remove this line, as non existing files were already removed in Analysis1
    SplitSessions = '';
    SplitBandwidthValue = 6
    MaxColumn = 'TimeREM'
    AgeLimit = 0.5
end

Metadata.RecordingIndex = transpose(1:size(Metadata,1)); % TEMP: whenever re-run everything, this will be handled correctly by analysis1
% some NIN recordings had participants used across multiple studies. The
% files are saved with study specific names, but for analyses, they get
% renamed to one single participant code so they don't get accidentally
% counted as seperate individuals
Metadata = fix_nin_sessions(Metadata);

% originally also included other recordings, like 3-7 y.i. but they give a
% false sense of a wider sample size and the data quality sucks anyway, so
% tossing.
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};

Metadata(strcmp(Metadata.Lab, 'Providence'), :) = [];
Metadata(~ismember(Metadata.Group, {'ADHD', 'HC', 'insomnia'}), :) = [];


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
