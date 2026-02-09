function OutcomeVariables = get_outcome_variables(Metadata)

NotOutcomeVariables = {'Dataset', 'Participant', 'Session', 'SessionUnique', 'Sex', 'Participant_unique', 'Handedness', ...
    'Age', 'Group', 'Subgroup', 'Condition', 'Hour', 'Task', 'Index', 'AgeGroups', 'EquispacedAges', 'Lab'};

AllVariables = Metadata.Properties.VariableNames;
OutcomeVariables = setdiff(AllVariables, NotOutcomeVariables);