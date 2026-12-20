% TEST_FT3_SOURCE_CONTRIBUTIONS
% Pins what compute_fT3_source_contributions promises, on the committed
% fixture (fast tier: no data/ needed).
%
%   1. Exact: the per-process waves add back up to the saved Bode fT3 output.
%   2. The fair-split share stays in [0, 1], even where waves cancel.
%   3. Which process leads does not depend on the share definition: share
%      > 1/2 exactly when conversion's wave alone is bigger than DNS's.
%
% Checks 2-3 give IC random amplitudes and phases in a copy of the fixture
% and use every point, not just the admissible ones (the fixture has only a
% handful): they are properties of the formula, so they must hold for any
% inputs.

test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);
results = load_monte_carlo_results(fullfile(repo_root, 'tests', 'fixtures', ...
    'legacy_figure_3_subsample.mat'), 'ApplyPhaseMod', true);
bounds = config_filtering_bounds();

%% 1. Reconstruction against the saved Bode output
src = compute_fT3_source_contributions(results, bounds);
assert(any(src.valid), 'Fixture has no admissible points; the test checks nothing');
pc = results.outputs.percentage_change.fT3B(:).';
pz = results.outputs.phase_change.fT3B(:).';
saved = pc(src.valid) .* exp(1i * deg2rad(pz(src.valid)));
relerr = abs(src.T - saved) ./ abs(saved);
assert(max(relerr) < 1e-3, ...
    'Per-process waves do not add up to the saved fT3 output (worst rel. error %.2g)', max(relerr));
fprintf('1. Reconstruction: worst relative error %.1e over %d points\n', max(relerr), nnz(src.valid));

%% 2-3. Bounds and label agreement with conversion switched on
rng(7);
n = numel(results.outputs.phase_change.fT3B);
r2 = results;
r2.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold = 10.^(6*rand(1, n) - 3);
a = 360 * rand(1, n) - 180;                     % conversion phase independent of DNS
r2.inputs.phases.alpha_T3_intrathyroidal = a;
r2.inputs.phases.alpha_T4_intrathyroidal = PHASE_MOD(a - 180);
all_points = bounds;
all_points.fT3B_phase_min = -inf; all_points.fT3B_phase_max = inf;
all_points.ratio_min = 0;         all_points.ratio_max = inf;
s2 = compute_fT3_source_contributions(r2, all_points);
assert(all(s2.conv_share >= -1e-12 & s2.conv_share <= 1 + 1e-12), ...
    'Fair-split share left [0, 1] (range [%g, %g])', min(s2.conv_share), max(s2.conv_share));
cancel = abs(s2.T) ./ (abs(s2.I) + abs(s2.D));
assert(any(cancel < 0.5), 'Random phases produced no strong cancellation; check 2 is vacuous');
lead_fair = s2.conv_share > 0.5;
lead_size = abs(s2.I) > abs(s2.D);
assert(isequal(lead_fair, lead_size), ...
    'Fair split and size comparison disagree on the leading process for %d points', nnz(lead_fair ~= lead_size));
fprintf('2-3. Share in [0, 1] and leader agreement hold for %d points (%.0f%% strongly cancelling)\n', ...
    numel(cancel), 100*mean(cancel < 0.5));
