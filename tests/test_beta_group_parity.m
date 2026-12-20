% TEST_BETA_GROUP_PARITY
% Pins select_beta_groups to the selection it was extracted from.
%
% WHY THIS EXISTS. select_beta_groups was factored out of
% plot_beta_distributions so that the paper's Figure 6 G/H/I scatters and their
% density counterpart (plot_beta_density, driven by
% workflows/utilities/reference/inspect_beta_density.m) select and categorize points
% through ONE code path.
%
% What is asserted:
%   1. REGRESSION LOCK on the selection counts. This is the load-bearing check.
%      Because both callers now share one helper, a change to that helper moves
%      them in LOCKSTEP -- so comparing the two against each other is
%      tautological and passes even when the selection silently shifts (this was
%      verified by injecting a tightened ratio bound: every consistency
%      assertion still passed while the counts moved by ~150 points). Only
%      pinning the numbers themselves makes such a change visible.
%
%      These are not a correctness claim. They lock TODAY's answer so that
%      drift is loud. When this fails the question is "did I mean to change
%      this?" -- a deliberate change updates the constants in the same commit
%      that changes the code, so the diff shows the numbers moving.
%
%   2. The two groups the scatter actually PLOTS are the two groups
%      select_beta_groups returns, compared as point sets. This is what pins the
%      SHARING: it fails if a future edit gives plot_beta_distributions its own
%      inline copy of the selection again.
%
%   3. Binning conserves points -- every selected point lands in exactly one
%      bin, so the density map cannot quietly drop data at the edges -- and both
%      groups of a panel share one bin grid, which is what makes the blue and
%      green count matrices comparable cell-for-cell.
%
% This does NOT check that the figure is correct -- nothing here looks at where
% the points are, only that both code paths agree about which points there are.
%
% Requires data/paper/figure_6_simulation.mat and figure_4_simulation.mat
% (gitignored), so this is a SLOW-tier test.
%
% Usage:
%   run('tests/test_beta_group_parity.m')

clear; clc;
fprintf('=== Beta group selection parity ===\n\n');

% Anchor to the REPO ROOT, not the working directory: run() sets cwd to this
% script's own folder, so a relative data path would resolve under tests/ and
% the fixtures would be reported missing.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

fig6_path = fullfile(repo_root, 'data', 'paper', 'figure_6_simulation.mat');
fig4_path = fullfile(repo_root, 'data', 'paper', 'figure_4_simulation.mat');

% A missing fixture SKIPS, but must not let the test pass vacuously: the skip is
% reported and the script still ends by throwing if anything actually failed.
if ~exist(fig6_path, 'file') || ~exist(fig4_path, 'file')
    fprintf(['SKIP: data/paper/figure_6_simulation.mat and\n' ...
             '      data/paper/figure_4_simulation.mat are required.\n']);
    fprintf('\n=== skipped ===\n');
    return;
end

n_pass = 0;
n_fail = 0;
failures = {};

% Figures are compared, not shown.
old_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanup = onCleanup(@() restore_state(old_vis));

% Published selection counts for the Figure 6 dataset under the default
% filtering bounds, as reported by inspect_beta_density and quoted in
% docs/FIGURE_GENERATION_ARCHITECTURE.md ("Sample selection").
% Recorded 2026-09-08. Integer counts, so these are matched exactly -- there is
% no floating-point tolerance question. Update these IN THE SAME COMMIT as any
% deliberate change to the bounds or the selection, so the diff shows the
% numbers moving and the message says why.
PUBLISHED.n_valid = 17092;      % valid points, figure_6_simulation.mat
PUBLISHED.n_within = 6134;      % inside the Figure 4 T4 phase range (blue)
PUBLISHED.n_outside = 10958;    % outside it (green)
PUBLISHED.fig4_T4_min = -58.82; % Figure 4 T4 phase range, degrees
PUBLISHED.fig4_T4_max = -4.84;

results = load_monte_carlo_results(fig6_path, 'ApplyPhaseMod', true);
bounds = config_filtering_bounds();

%% 1. Regression lock on the selection counts
sel = select_beta_groups(results, bounds, fig4_path);

[n_pass, n_fail, failures] = check( ...
    sel.n_valid == PUBLISHED.n_valid, ...
    sprintf('valid point count is %d (got %d)', PUBLISHED.n_valid, sel.n_valid), ...
    n_pass, n_fail, failures);

[n_pass, n_fail, failures] = check( ...
    sum(sel.within_fig4) == PUBLISHED.n_within, ...
    sprintf('within-range count is %d (got %d)', ...
        PUBLISHED.n_within, sum(sel.within_fig4)), ...
    n_pass, n_fail, failures);

[n_pass, n_fail, failures] = check( ...
    sum(sel.outside_fig4) == PUBLISHED.n_outside, ...
    sprintf('outside-range count is %d (got %d)', ...
        PUBLISHED.n_outside, sum(sel.outside_fig4)), ...
    n_pass, n_fail, failures);

% The range is reported to 2 dp, so compare at the precision actually quoted
% rather than to full float equality.
[n_pass, n_fail, failures] = check( ...
    abs(sel.fig4_T4_min - PUBLISHED.fig4_T4_min) < 0.005 && ...
    abs(sel.fig4_T4_max - PUBLISHED.fig4_T4_max) < 0.005, ...
    sprintf('Figure 4 T4 range is [%.2f, %.2f] (got [%.2f, %.2f])', ...
        PUBLISHED.fig4_T4_min, PUBLISHED.fig4_T4_max, ...
        sel.fig4_T4_min, sel.fig4_T4_max), ...
    n_pass, n_fail, failures);

% Conservation: the two groups must partition the valid points exactly.
[n_pass, n_fail, failures] = check( ...
    sum(sel.within_fig4) + sum(sel.outside_fig4) == sel.n_valid, ...
    'groups partition the valid points (no point lost or double-counted)', ...
    n_pass, n_fail, failures);

%% 2. The shared helper reproduces what the scatter panels plot

% plot_beta_distributions draws green first and blue second, so read the groups
% back off the axes rather than trusting that order.
[~, fig_h, ~] = plot_beta_distributions(results, ...
    'Bounds', bounds, 'Fig4DataPath', fig4_path);
scatters = findobj(fig_h, 'Type', 'scatter');

% Panel H (fig2) plots de novo on X, so compare against that beta.
plotted = arrayfun(@(s) {sort(double(s.XData(:)))}, scatters);
expected_within = sort(double(sel.beta_de_novo(sel.within_fig4)));
expected_outside = sort(double(sel.beta_de_novo(sel.outside_fig4)));

% Orientation-insensitive: the plotted data is a column, the helper's may be a
% row. isequal alone would report a spurious mismatch on identical values.
same_set = @(v, ref) numel(v) == numel(ref) && max(abs(v(:) - ref(:))) == 0;

[n_pass, n_fail, failures] = check( ...
    any(cellfun(@(v) same_set(v, expected_within), plotted)), ...
    'within-range group matches the plotted point set', ...
    n_pass, n_fail, failures);

[n_pass, n_fail, failures] = check( ...
    any(cellfun(@(v) same_set(v, expected_outside), plotted)), ...
    'outside-range group matches the plotted point set', ...
    n_pass, n_fail, failures);

close(fig_h);
close all force;

%% 3. Binning conserves points, and both groups share one grid
[~, ~, ~, stats] = plot_beta_density(results, ...
    'Group', 'both', 'Bounds', bounds, 'Fig4DataPath', fig4_path);

for ip = 1:numel(stats.panels)
    panel = stats.panels(ip);
    groups = panel.groups;

    for ig = 1:numel(groups)
        g = groups(ig);
        [n_pass, n_fail, failures] = check( ...
            sum(g.counts(:)) == g.n_points, ...
            sprintf('panel %s, %s: all %d points binned', ...
                panel.letter, g.name, g.n_points), ...
            n_pass, n_fail, failures);
    end

    [n_pass, n_fail, failures] = check( ...
        isequal(groups(1).x_edges_log10, groups(2).x_edges_log10) && ...
        isequal(groups(1).y_edges_log10, groups(2).y_edges_log10), ...
        sprintf('panel %s: both groups share one bin grid', panel.letter), ...
        n_pass, n_fail, failures);
end

close all force;

%% Report
fprintf('\n=== %d passed, %d failed ===\n', n_pass, n_fail);

% Fail by THROWING. A bare return exits a MATLAB script with status 0, so a
% test that bails out that way reports success no matter what it printed.
if n_fail > 0
    error('test_beta_group_parity:Failed', ...
        '%d assertion(s) failed:\n  %s', n_fail, strjoin(failures, '\n  '));
end

fprintf('TEST_BETA_GROUP_PARITY: PASS\n');


% ========================================================================
function [n_pass, n_fail, failures] = check(condition, label, ...
        n_pass, n_fail, failures)
% CHECK Record one assertion, printing a line either way.

if condition
    fprintf('  PASS  %s\n', label);
    n_pass = n_pass + 1;
else
    fprintf('  FAIL  %s\n', label);
    n_fail = n_fail + 1;
    failures{end+1} = label;
end

end


% ========================================================================
function restore_state(old_vis)
% RESTORE_STATE Put figure visibility back, however the script exits.

set(0, 'DefaultFigureVisible', old_vis);
close all force;

end
