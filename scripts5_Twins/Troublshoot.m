% UNUSED: exploratory twin-file diagnostic; not part of the V2.2 analysis.

Destination  = 'D:\Data\Twins\Processed\Troubleshoot';


Parameters = twinParameters();
Paths = Parameters.Paths;


PowerFiles = oscip.list_filenames(Paths.Power, '.mat');

for FileIdx = 1:numel(PowerFiles)

    File = PowerFiles{FileIdx};
    % load(fullfile(Paths.Scoring, ScoringFile), 'stageData')
    load(fullfile(Paths.Power, File), 'f', 'spec')
    EpochPower = permute(spec, [3 2 1]);

    Time = 1:size(EpochPower, 2);
    EpochPower(EpochPower==0) = nan;
    Data = mean(log(EpochPower), 1, 'omitnan');
    Band = Data(:, :, dsearchn(f, 1):dsearchn(f, 45));
    CLims = quantile(Band(:), [.1 .99]);
    if all(isnan(CLims)) || CLims(1)==CLims(2)
        disp(['Skipping ', File])
        continue
    end
    figure('Units','centimeters', 'Position', [0 0 20 10]);
    oscip.plot.spectral_hypnogram(squeeze(Data), f, Time, CLims, [0 45])
    chART.save_figure(replace(File, '.mat', '_TF.png'), Destination)
    close
end

%%
ScoringFiles =  oscip.list_filenames(Paths.Scoring, '.mat');

for FileIdx = 1:numel(ScoringFiles)

    File = ScoringFiles{FileIdx};
    load(fullfile(Paths.Scoring, File), 'stageData')
    OldScoring = stageData.stages;
    Scoring = nan(1, numel(OldScoring));
    Scoring(OldScoring==0) = 0; % wake
    Scoring(OldScoring==1) = -1; % n1
    Scoring(OldScoring==2) = -2; % N2
    Scoring(OldScoring==3) = -3; % N3
    Scoring(OldScoring==4) = -3; % N3
    Scoring(OldScoring==5) = 1; % REM
    Time = 1:numel(Scoring);

    figure('Units','centimeters', 'Position', [0 0 20 10]);
    plot(Time, Scoring);
    axis tight
    box off
    chART.save_figure(replace(File, '.mat', '_Scoring.png'), Destination)
    close
end
