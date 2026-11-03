function AllCycleData = adjust_cycle_data(AllCycleData, Metadata)
% Apply recording-level identity corrections to a table of sleep cycles.
% Metadata must be the first output of adjust_metadata, applied once to the
% recording-level table associated with AllCycleData. Its RecordingIndex
% values must still identify the original recordings in that cache.
%
% Match each cycle to its recording, remove cycles from excluded recordings,
% and copy the corrected Participant, Session, and Group. Multiple cycles
% from one recording receive the same identities. Keep their RecordingIndex,
% cycle measurements, and relative row order unchanged.

[Keep, RowIdx] = ismember(AllCycleData.RecordingIndex, Metadata.RecordingIndex);
AllCycleData = AllCycleData(Keep, :);
RowIdx = RowIdx(Keep);
AllCycleData.Participant = Metadata.Participant(RowIdx);
AllCycleData.Session = Metadata.Session(RowIdx);
AllCycleData.Group = Metadata.Group(RowIdx);
end
