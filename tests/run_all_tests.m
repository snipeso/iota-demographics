clear
clc

Root = fileparts(fileparts(mfilename('fullpath')));
addpath(Root)
addpath(genpath(fullfile(Root, 'functions'))) % stats, stats_disp, fdr_bh, ICC, ...
addpath(genpath(fullfile(Root, 'tests')))

TestFunctions = { ...
    @test_adjust_cycle_data, ...
    @test_sigm_fit_basic, ...
    @test_parameterize_transitions, ...
    @test_cohenD, ...
    @test_paired_ttest, ...
    @test_unpaired_ttest, ...
    @test_compare_corr, ...
    @test_select_lme_interactions, ...
    @test_fdr_matrix, ...
    @test_stat_strings, ...
    @test_stat_fragments, ...
    @test_icc, ...
    @test_demographics_report, ...
    };

fprintf('Running %d tests for iota-demographics\n', numel(TestFunctions))

% Collect failures (name + message + location) and report them all at the END,
% so a clc inside any test (e.g. commonParameters) cannot wipe the report.
FailNames = {};
FailInfo  = {};
for TestIdx = 1:numel(TestFunctions)
    TestFunction = TestFunctions{TestIdx};
    Name = func2str(TestFunction);
    try
        feval(TestFunction);
        fprintf('  %s ... ok\n', Name)
    catch ME
        Where = '';
        if ~isempty(ME.stack)
            Where = sprintf(' [%s:%d]', ME.stack(1).name, ME.stack(1).line);
        end
        FailNames{end+1} = Name; %#ok<SAGROW>
        FailInfo{end+1}  = sprintf('%s%s', ME.message, Where); %#ok<SAGROW>
        fprintf('  %s ... FAIL\n', Name)
    end
end

fprintf('\n========================================\n')
if isempty(FailNames)
    fprintf('All %d tests passed.\n', numel(TestFunctions))
else
    fprintf('%d of %d tests FAILED:\n', numel(FailNames), numel(TestFunctions))
    for k = 1:numel(FailNames)
        fprintf('  - %s: %s\n', FailNames{k}, FailInfo{k})
    end
end
fprintf('========================================\n')
