function [Metadata, MetadataUnique, Metadata1, Metadata2] = adjust_metadata(Metadata, RemoveNonExisting)

Metadata = fix_nin_sessions(Metadata);
Metadata.Group(strcmp(Metadata.Group, 'control')) = {'HC'};

if RemoveNonExisting
    Metadata(~Metadata.Exists, :) = [];
end

[Metadata1, Metadata2] = match_sessions(Metadata, 1, 2);
MetadataUnique = unique_metadata(Metadata, 'Participant', false, true); % CLAUDETODO, make sure this selection is used throughout the code for selecting unique metadata, by creating a variable in parameters wich is PreferSession2 = true;
