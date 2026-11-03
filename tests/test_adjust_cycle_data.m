function test_adjust_cycle_data()
% Reordered metadata must map repeated cycle rows by recording, not position.
Metadata = table([3; 1], {'P3'; 'P1'}, [2; 1], {'HC'; 'insomnia'}, ...
    'VariableNames', {'RecordingIndex', 'Participant', 'Session', 'Group'});
AllCycleData = table([1; 3; 1; 2; 3], ...
    {'old1'; 'old3'; 'old1'; 'excluded'; 'old3'}, ones(5, 1), ...
    repmat({'control'}, 5, 1), [1; 1; 2; 1; 2], [10; 20; 30; 40; 50], ...
    'VariableNames', {'RecordingIndex', 'Participant', 'Session', 'Group', ...
    'CycleIdx', 'REMDur'});

AdjustedCycleData = adjust_cycle_data(AllCycleData, Metadata);
assert(isequal(AdjustedCycleData.RecordingIndex, [1; 3; 1; 3]))
assert(isequal(AdjustedCycleData.Participant, {'P1'; 'P3'; 'P1'; 'P3'}))
assert(isequal(AdjustedCycleData.Session, [1; 2; 1; 2]))
assert(isequal(AdjustedCycleData.Group, {'insomnia'; 'HC'; 'insomnia'; 'HC'}))
assert(isequal(AdjustedCycleData.CycleIdx, [1; 1; 2; 2]))
assert(isequal(AdjustedCycleData.REMDur, [10; 20; 30; 50]))
end
