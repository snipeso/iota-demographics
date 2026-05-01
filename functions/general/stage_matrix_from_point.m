function [StageTally, ScoringIndexes] = stage_matrix_from_point(Scoring, ScoringIndexes, StartIndexes, nEpochs, Direction)
arguments
    Scoring
    ScoringIndexes
    StartIndexes
    nEpochs = 20;
    Direction = 'after';
end
% Creates a matrix that is nEpochs x 6, with each column indicating the
% sleep stages -3 to 1 and a sixth indicating "anything else".
% If there is only one start index, then it will be 0s and 1s.
% nEpochs is how many epochs to go in each direction.
% Direction is whether to go "before", "after" or "both" from the start
% point.


if strcmp(Direction, 'both')
    StageTally = zeros(nEpochs*2-1, numel(ScoringIndexes));
else
    StageTally = zeros(nEpochs, numel(ScoringIndexes));
end

for StartIdx = 1:numel(StartIndexes)
    for StageIdx = 1:numel(ScoringIndexes)
        Start = StartIndexes(StartIdx);

        switch Direction
            case 'before'
                if Start < nEpochs
                    Chunk = nan(1, nEpochs);
                    Chunk((nEpochs-Start+1):end) = Scoring(1:Start);
                else
                    Chunk = Scoring((Start-nEpochs+1):Start);
                end
            case 'after'
                if (Start + nEpochs) > numel(Scoring)
                    Chunk = nan(1, nEpochs);
                    Chunk(1:(numel(Scoring)-Start+1)) = Scoring(Start:end);
                else
                    Chunk = Scoring(Start:(Start+nEpochs-1));
                end
            case 'both'
                if Start < nEpochs
                    Chunk = nan(1, nEpochs*2-1);
                    Chunk((nEpochs-Start+1):end) = Scoring(1:(Start+nEpochs-1));
                elseif (Start + nEpochs) > numel(Scoring)
                    Chunk = nan(1, nEpochs*2-1);
                    Chunk(1:(nEpochs+numel(Scoring)-Start)) = Scoring((Start-nEpochs+1):end);
                else
                    Chunk = Scoring((Start-nEpochs+1):(Start+nEpochs-1));
                end
            otherwise
                error('wrong direction for stage_matrix_from_point.m')
        end

        isStageInChunk = Chunk == ScoringIndexes(StageIdx);
        StageTally(:, StageIdx) = StageTally(:, StageIdx)' + isStageInChunk;
    end
end
end
