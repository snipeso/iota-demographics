function plot_all_bursts(EEG, Bursts, WindowSize, YGap, BandLabels, Colors)
% Interactive scrolling EEG viewer with band-colored burst overlays.
% Data is rendered once; scrolling only changes xlim. Burst overlays are
% built as NaN-separated polylines (one Line object per band) to avoid the
% OpenGL "Could not find node in peer tree" error that hits sparse channel
% x time NaN matrices on the hardware renderer.
%
% Controls:
%   slider (bottom)         drag to position the window
%   left/right arrow keys   step by one window (shift = half window)
%   home / end              jump to start / end
%   mouse wheel             quarter-window step
%
% Inputs (all optional except EEG):
%   Bursts      struct array with fields Band, Start, End, ChannelIndex
%   BandLabels  cell of band names to overlay (default: unique({Bursts.Band}))
%   Colors      numel(BandLabels) x 3 RGB matrix (default: pink gradient)
%   YGap        vertical channel spacing (default 20)
%   WindowSize  visible window in seconds (default 10)

arguments
    EEG struct
    Bursts struct = struct([])
    WindowSize (1,1) double = 10
    YGap (1,1) double = 20
    BandLabels cell = {}
    Colors double = []
end

SampleRate = EEG.srate;
[nChannels, nSamples] = size(EEG.data);
Time = (0:nSamples-1) / SampleRate;
TotalDuration = nSamples / SampleRate;
YOffsets = (YGap*nChannels:-YGap:YGap)';

if isempty(BandLabels) && ~isempty(Bursts) && isfield(Bursts, 'Band')
    BandLabels = unique({Bursts.Band});
end
if isempty(Colors) && ~isempty(BandLabels)
    Colors = chART.color_picker(numel(BandLabels), '', 'pink');
end

%%% figure (painters renderer avoids OpenGL hiccups with NaN-heavy data)
Fig = figure('Units','normalized', 'Position',[.05 .1 .9 .8], ...
    'Renderer','painters', 'KeyPressFcn', @key_callback, ...
    'WindowScrollWheelFcn', @wheel_callback);

Ax = axes('Parent', Fig, 'Units','normalized', 'Position',[.06 .12 .82 .83]);
hold(Ax, 'on')

%%% gray EEG (dense, no NaNs -> matrix plot is fine)
plot(Ax, Time, EEG.data' + YOffsets', 'Color',[.6 .6 .6], 'LineWidth', .5, 'HandleVisibility','off');

%%% per-band burst overlays as NaN-separated polylines
for BandIdx = 1:numel(BandLabels)
    BandBursts = Bursts(strcmp({Bursts.Band}, BandLabels{BandIdx}));

    [X, Y] = burst_segments(BandBursts, EEG.data, Time, YOffsets);

    plot(Ax, X, Y, 'Color', Colors(BandIdx,:), 'LineWidth', 1, ...
        'DisplayName', BandLabels{BandIdx});
end

%%% axes cosmetics
ylim(Ax, [0, YGap*(nChannels+1)])
yticks(Ax, flip(YOffsets))
if isfield(EEG, 'chanlocs') && numel(EEG.chanlocs) == nChannels
    yticklabels(Ax, flip({EEG.chanlocs.labels}))
else
    yticklabels(Ax, flip(string(1:nChannels)))
end
xlabel(Ax, 'Time (s)');
box(Ax, 'off')
if ~isempty(BandLabels); legend(Ax, 'Location','eastoutside'); end

%%% state + slider
SliderMax = max(WindowSize, TotalDuration - WindowSize);
StartTime = 0;

Slider = uicontrol(Fig, 'Style','slider', 'Units','normalized', ...
    'Position',[.06 .04 .82 .03], 'Min', 0, 'Max', SliderMax, 'Value', 0, ...
    'SliderStep', [WindowSize/SliderMax, WindowSize/SliderMax*5], ...
    'Callback', @slider_callback);

update_window()


%%% nested callbacks
    function slider_callback(src, ~)
        StartTime = src.Value;
        update_window()
        uicontrol(Fig);
    end

    function key_callback(~, event)
        Step = WindowSize;
        if any(strcmp(event.Modifier, 'shift')); Step = WindowSize/2; end
        switch event.Key
            case 'rightarrow'; StartTime = min(SliderMax, StartTime + Step);
            case 'leftarrow';  StartTime = max(0,         StartTime - Step);
            case 'home';       StartTime = 0;
            case 'end';        StartTime = SliderMax;
            otherwise; return
        end
        Slider.Value = StartTime;
        update_window()
    end

    function wheel_callback(~, event)
        StartTime = min(SliderMax, max(0, StartTime + event.VerticalScrollCount * WindowSize/4));
        Slider.Value = StartTime;
        update_window()
    end

    function update_window()
        xlim(Ax, [StartTime, min(TotalDuration, StartTime + WindowSize)])
        title(Ax, sprintf('%.1f - %.1f s of %.1f s', StartTime, StartTime + WindowSize, TotalDuration));
    end
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% functions

function [X, Y] = burst_segments(Bursts, Data, Time, YOffsets)
% Builds two row vectors (X, Y) where each burst is one segment separated
% from the next by a NaN. plot(X, Y) draws all bursts as a single Line.

if isempty(Bursts) || ~isfield(Bursts, 'Start')
    X = []; Y = []; return
end

nBursts = numel(Bursts);
% pre-allocate generously; trim at the end
TotalSamples = sum([Bursts.End] - [Bursts.Start] + 1) + nBursts;
X = nan(1, TotalSamples);
Y = nan(1, TotalSamples);

Cursor = 1;
for BurstIdx = 1:nBursts
    B = Bursts(BurstIdx);
    Idx = B.Start:B.End;
    Len = numel(Idx);
    X(Cursor:Cursor+Len-1) = Time(Idx);
    Y(Cursor:Cursor+Len-1) = Data(B.ChannelIndex, Idx) + YOffsets(B.ChannelIndex);
    Cursor = Cursor + Len + 1; % leave the NaN gap between bursts
end
end
