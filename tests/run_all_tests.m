function results = run_all_tests(varargin)
% RUN_ALL_TESTS Run the test suite and return a non-zero exit code on failure.
%
% Every test in tests/ is a SCRIPT, and a script signals failure by throwing.
% This runner catches that, records it, and reports a tally -- so the suite can
% gate a push or a merge instead of relying on somebody reading the scrollback.
%
% Syntax:
%   run_all_tests                      % everything
%   run_all_tests('Tier', 'fast')      % only tests that need no stored data
%   run_all_tests('Stop', true)        % halt at the first failure
%
% Optional Name-Value Pairs:
%   'Tier' - 'all' (default), 'fast', or 'slow'
%              fast: no stored data, no generated figures. Runs on any clone.
%              slow: needs data/paper/ or previously generated figures.
%   'Stop' - Stop at the first failing test (default: false)
%
% Output:
%   results - struct array with .name, .passed, .seconds, .message
%
% Exit code:
%   Throws if any test failed, so `matlab -batch "run_all_tests"` exits 1.
%   That is the whole point: MATLAB exits 0 for a script that merely PRINTS a
%   failure, which is how test_legacy_file_loading and test_figure_generation
%   both sat green for months while checking nothing.
%
% Example:
%   matlab -batch "setup_paths; cd tests; run_all_tests('Tier','fast')"
%
% See also: tests/README.md, tests/fixtures/README.md

p = inputParser;
addParameter(p, 'Tier', 'all', @(x) ismember(x, {'all', 'fast', 'slow'}));
addParameter(p, 'Stop', false, @islogical);
parse(p, varargin{:});
tier = p.Results.Tier;

% Anchor to the repo root from this file's own location, so the runner works
% from any working directory.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

% Tier assignment is declared here rather than sniffed from the file, because
% "does this test need data" is a fact about intent, not something to guess
% from a grep for 'data/paper' that also matches a comment.
%
% fast = needs nothing but the repo itself (fixtures count as the repo, since
%        they are committed). These run on a clone with no downloads.
% slow = needs data/paper/ (not in git; see data/README.md), figures from a
%        prior reproduce_paper run, or a model solve of a minute or more.
suite = {
    'test_function_resolution',           'fast'
    'test_figure_s_numbering',            'fast'
    'test_folder_creation',               'fast'
    'test_initialize_pbk_model',          'fast'
    'test_generate_monte_carlo_scenarios','fast'
    'test_model_invariants',              'fast'
    'test_legacy_file_loading',           'fast'
    'test_legacy_alpha_T4_liver',         'fast'
    'test_figure_generation',             'fast'
    'test_output_path_resolution',        'fast'
    'test_fT3_source_contributions',      'fast'
    'test_core_functions',                'slow'
    'test_figure_2_layout',               'slow'
    'test_figure_2_sweep',                'slow'
    'test_run_monte_carlo',               'slow'
    'test_axis_terminology',              'slow'
    'test_tier_sample_circles',           'slow'
    'test_figure_line_style',             'slow'
    'test_figure_10_layout',              'slow'
    'test_beta_group_parity',             'slow'
    'test_figure_3_ranges',               'slow'
    'test_published_axes',                'slow'
};

selected = suite;
if ~strcmp(tier, 'all')
    selected = suite(strcmp(suite(:,2), tier), :);
end

fprintf('\n=== Running %d test(s), tier: %s ===\n\n', size(selected, 1), tier);

results = struct('name', {}, 'passed', {}, 'seconds', {}, 'message', {});

for i = 1:size(selected, 1)
    name = selected{i, 1};
    path = fullfile(test_root, [name '.m']);

    fprintf('--- %s ', name);
    fprintf('%s', repmat('-', 1, max(0, 44 - numel(name))));
    fprintf('\n');

    % Each test runs inside its own function so the runner's workspace is
    % protected. Most of these scripts begin with `clear`, which clears the
    % workspace of whatever is executing them -- calling run() directly from
    % here wipes the loop counter and the timer, and the runner dies with
    % "Reference to a cleared variable t0" partway through the suite.
    % run_one_isolated has nothing worth clearing.
    t0 = tic;
    [passed, message] = run_one_isolated(path);
    elapsed = toc(t0);

    % Tests open figures; leaking them across a long suite exhausts handles.
    close all force;

    results(end+1) = struct('name', name, 'passed', passed, ...
        'seconds', elapsed, 'message', message); %#ok<AGROW>

    if passed
        fprintf('    PASS  (%.1f s)\n\n', elapsed);
    else
        fprintf('    FAIL  (%.1f s): %s\n\n', elapsed, message);
        if p.Results.Stop
            fprintf('Stopping at first failure (''Stop'', true).\n');
            break;
        end
    end
end

%% Summary
n_pass = sum([results.passed]);
n_fail = sum(~[results.passed]);
total_s = sum([results.seconds]);

fprintf('==================================================\n');
fprintf('  %d passed, %d failed   (%.1f s total)\n', n_pass, n_fail, total_s);
if n_fail > 0
    fprintf('\n  Failing:\n');
    for i = find(~[results.passed])
        fprintf('    %-38s %s\n', results(i).name, results(i).message);
    end
end
fprintf('==================================================\n\n');

if n_fail > 0
    error('runAllTests:failures', '%d of %d test(s) failed.', ...
        n_fail, numel(results));
end
end

function [passed, message] = run_one_isolated(script_path)
% Run one test script in a workspace it is free to clear.
%
% The test scripts begin with `clear`, which clears the workspace of whatever
% is executing them -- including this function's own output variables. So the
% verdict cannot live in a normal local: `clear` would delete it and MATLAB
% would report "Output argument 'passed' not assigned".
%
% PERSISTENT variables survive `clear` (only `clear functions` removes them),
% so the verdict is recorded there and copied out after the script returns.
% The persistent is reset on entry, so a stale verdict cannot leak from the
% previous test.
persistent verdict_ok verdict_msg
verdict_ok  = false;
verdict_msg = 'test did not complete';

try
    run(script_path);
    verdict_ok  = true;
    verdict_msg = '';
catch ME
    verdict_ok  = false;
    verdict_msg = ME.message;
end

passed  = verdict_ok;
message = verdict_msg;
end
