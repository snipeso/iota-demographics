figure

for ChIdx = 1:size(EEG_ch.data, 1)
    subplot(11, 12, ChIdx)
    histogram(movstd(EEG_ch.data(ChIdx, :), 800), 0:.1:100)
    xlim([0 15])
    ylim([0 50])
    A=1;
end


%%

for ChIdx = 1:size(EEG_ch.data, 1)
    disp([num2str(ChIdx), ' % zeros: ', num2str(round(100*nnz(diff(EEG_ch.data(ChIdx, :))==0)/size(EEG_ch.data, 2)))])
end




%%
figure

Window = [200 400 600 800 1000 1200 1400];

%%
for ChIdx = 1:size(EEG_ch.data, 1)

    Y = nan(1, numel(Window));
    for WIdx = 1:numel(Window)
        Y(WIdx) = min(movstd(EEG_ch.data(ChIdx, :), Window(WIdx)));
    end

    subplot(11, 12, ChIdx)
    plot(Window, Y, 'o-')
    ylim([0 15])
    A=1;
end
