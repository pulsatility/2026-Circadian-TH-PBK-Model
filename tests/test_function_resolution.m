% TEST_FUNCTION_RESOLUTION
% Every function the figure pipeline calls resolves on the path, and the
% functions that were deliberately retired do not.
%
% WHY THIS EXISTS. Functions here have been renamed and moved several times
% (the supplementary figures were renumbered on 2026-12-04; the per-figure
% drivers were folded into reproduce_paper on 2026-12-18). MATLAB requires a
% function's name to match its file, so each move leaves room for a dangling
% call that nothing catches until someone gets "Undefined function". The
% second half checks that retired names STOP resolving, so a stale copy on the
% path cannot be picked up instead of the replacement.
%
% Usage:
%   run('tests/test_function_resolution.m')

clc;
fprintf('=== Function resolution ===\n\n');

n_pass = 0; n_fail = 0;

% Anchor to the repo root. run() sets the working directory to this script's
% own folder, so a relative path would resolve against tests/ -- the same trap
% that made test_figure_9_layout silently skip every check.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

old_dir = pwd;
cleanup_dir = onCleanup(@() cd(old_dir));
cd(repo_root);
setup_paths;

%% Must resolve: the entry points and the live figure pipeline
must_exist = { ...
    'reproduce_paper',                    'entry point: every paper figure'; ...
    'run_monte_carlo',                    'entry point: new simulations'; ...
    'build_figure_2_panels',              'Figure 2 panels (deterministic sweep)'; ...
    'compute_figure_2_parameter_sweep',   'Figure 2 sweep'; ...
    'generate_figure_s1',                 'Figure S1 (Figure 6 parameter distributions)'; ...
    'generate_figure_s2',                 'Figure S2 (liver/RB tissue relationships)'; ...
    'generate_figure_s3',                 'Figure S3 (Bode vs ODE verification)'; ...
    'generate_figure_10',                 'Figure 10 (balanced tier)'; ...
    'generate_figure_s4',                 'Figure S4 (high intrathyroidal tier)'; ...
    'generate_figure_s5',                 'Figure S5 (high extrathyroidal tier)'; ...
    'analyze_tier_frequency_response',    'tier utility (unnumbered; any tier)'; ...
    'regenerate_tier_frequency_response', 'tier utility driver'; ...
    'compute_bode_s3_v2',                 'live engine -- the s3 in the name is historical'; ...
    'compute_bode_s3_v3',                 'live engine for Figure 10'; ...
    'compute_bode_metrics',               'metrics for the CSV'; ...
    'bode_panel_helpers',                 'shared panel styling'; ...
    'save_bode_figure',                   'shared save'; ...
    'select_tier_samples',                'tier sample selection' };

fprintf('Must resolve:\n');
for k = 1:size(must_exist, 1)
    name = must_exist{k,1};
    w = which(name);
    if isempty(w)
        fprintf('  FAIL  %-36s MISSING  (%s)\n', name, must_exist{k,2});
        n_fail = n_fail + 1;
    else
        fprintf('  PASS  %-36s %s\n', name, strrep(w, [repo_root filesep], ''));
        n_pass = n_pass + 1;
    end
end

%% Must NOT resolve: retired names
% A retired name that still resolves means a stale copy is on the path and a
% caller could bind to it instead of the replacement. The renumbered S figures
% cannot be caught by name alone (the old S1..S4 names still resolve, to
% different figures); test_figure_s_numbering pins which figure each draws.
must_not_exist = { ...
    'Bode_analysis_CMD',                  'replaced by run_monte_carlo + build_figure_2_panels'; ...
    'regenerate_figure_4',                'per-figure drivers replaced by reproduce_paper'; ...
    'regenerate_figure_s1',               'per-figure drivers replaced by reproduce_paper'; ...
    'compute_figure_2g_parameter_sweep',  'renamed compute_figure_2_parameter_sweep'; ...
    'generate_figure_6_supplement',       'renamed generate_figure_s1 (2026-12-04)'; ...
    'generate_figures_s3',                'withdrawn legacy Bode panels' };

fprintf('\nMust NOT resolve (retired names):\n');
for k = 1:size(must_not_exist, 1)
    name = must_not_exist{k,1};
    w = which(name);
    if isempty(w)
        fprintf('  PASS  %-30s gone  (%s)\n', name, must_not_exist{k,2});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %-30s STILL RESOLVES -> %s\n', name, w);
        n_fail = n_fail + 1;
    end
end

%% No file still calls a retired name
% Catches the substring-rename bug directly: a file that was renamed but whose
% internal calls were not. Comments are allowed to mention old names (the
% changelog and headers legitimately do), so only non-comment lines count.
fprintf('\nNo live call sites for retired names:\n');
retired = must_not_exist(:,1);
search_dirs = {'lib', 'workflows', 'models', 'config', 'tests'};
offenders = {};
for d = 1:numel(search_dirs)
    files = dir(fullfile(repo_root, search_dirs{d}, '**', '*.m'));
    for f = 1:numel(files)
        fpath = fullfile(files(f).folder, files(f).name);
        [~, this_fn] = fileparts(fpath);
        txt = fileread(fpath);
        lines = strsplit(txt, newline);
        for L = 1:numel(lines)
            line = strtrim(lines{L});
            if isempty(line) || startsWith(line, '%'), continue; end
            for r = 1:numel(retired)
                % A retired name followed by '(' is a call, not a mention.
                if contains(line, [retired{r} '(']) && ~strcmp(this_fn, retired{r})
                    offenders{end+1} = sprintf('%s:%d  %s', ...
                        strrep(fpath, [repo_root filesep], ''), L, retired{r}); %#ok<SAGROW>
                end
            end
        end
    end
end
if isempty(offenders)
    fprintf('  PASS  no .m file calls a retired name\n');
    n_pass = n_pass + 1;
else
    for k = 1:numel(offenders)
        fprintf('  FAIL  %s\n', offenders{k});
    end
    n_fail = n_fail + numel(offenders);
end

%% Report
fprintf('\n=== %d passed, %d failed ===\n', n_pass, n_fail);
if n_fail > 0
    % Throw, so run_all_tests sees the failure. Printing
    % FAIL alone left this test reporting success whatever it found.
    error('TEST_FUNCTION_RESOLUTION: FAIL (%d check(s) failed)', n_fail);
else
    fprintf('TEST_FUNCTION_RESOLUTION: PASS\n');
end
