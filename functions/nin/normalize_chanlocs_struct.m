function ChanlocsNorm = normalize_chanlocs_struct(Chanlocs, XRefs, YRefs, ZRefs)


X = [Chanlocs.X];
Y = [Chanlocs.Y];
Z = [Chanlocs.Z];

 [X_norm, Y_norm, Z_norm] = normalize_chanlocs(X, Y, Z, XRefs, YRefs, ZRefs);

 ChanlocsNorm = struct();

 for ChannelIdx = 1:numel(X)
    ChanlocsNorm(ChannelIdx).labels = Chanlocs(ChannelIdx).labels;
    ChanlocsNorm(ChannelIdx).X = X_norm(ChannelIdx);
    ChanlocsNorm(ChannelIdx).Y = Y_norm(ChannelIdx);
    ChanlocsNorm(ChannelIdx).Z = Z_norm(ChannelIdx);
 end
ChanlocsNorm = convertlocs(ChanlocsNorm, 'auto');