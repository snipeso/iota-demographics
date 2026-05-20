clear
clc

Root = fileparts(fileparts(mfilename('fullpath')));
addpath(Root)
addpath(genpath(fullfile(Root, 'tests')))

TestFunctions = { ...
    @test_sigm_fit_basic, ...
    % @test_fdr_matrix, ...
    % @test_cohenD, ...
    % @test_hedgesG, ...
    % @test_paired_ttest, ...
    % @test_unpaired_ttest, ...
    };

fprintf('Running %d tests for iota-demographics\n', numel(TestFunctions))

for TestIdx = 1:numel(TestFunctions)
    TestFunction = TestFunctions{TestIdx};
    fprintf('  %s ... ', func2str(TestFunction))
    feval(TestFunction);
    fprintf('ok\n')
end

fprintf('All tests passed.\n')
