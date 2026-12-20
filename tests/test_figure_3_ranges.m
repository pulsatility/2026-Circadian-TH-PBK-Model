% TEST_FIGURE_3_RANGES
% Pins the PAR and phase ranges the manuscript quotes for Figure 4 and for the
% Figure 3.
%
% WHY THIS EXISTS. The manuscript quotes three ranges across two sentences, and
% each is computed from a DIFFERENT subset of the same dataset:
%
%   "PARs [0.07, 1200] ... T4 phase [-4, 11] h"
%       -> the fT3B phase window ALONE, with no PAR filter.
%   "T4 restricted to [-3.9, -0.3] h ... T3 between [-3, 0] h (Fig. 4C)"
%       -> the FULL filter: fT3B phase window AND PAR window.
%   "most beta of T4 de novo synthesis >1 and alpha between [0, 3.7] h (3E)"
%       -> the same gold subset as panel C, read on the SAMPLED parameters
%          rather than the model outputs.
%
% Neither sentence says which basis it used, and the wrong choice looks
% plausible: applying the full filter to the first sentence gives PAR [1/3, 3]
% by construction, and applying no filter gives a T4 range of [-12, 12] h.
% Both are wrong but neither looks obviously wrong in isolation. So the bases
% are pinned here against the real datasets rather than left to be
% re-derived -- a number in a paper that nothing checks is a number that drifts.
%
% These are provenance guards, not a claim that the model is CORRECT.
%
% Requires data/paper/figure_4_simulation.mat and
% data/paper/figure_3_simulation.mat. Missing files SKIP, not fail.
%
% Usage:
%   run('tests/test_figure_3_ranges.m')

clear; clc;
fprintf('=== Figure 4 / Figure 3 quoted ranges ===\n\n');

% Anchor to the REPO ROOT, not the working directory: run() sets cwd to this
% script's own folder, so a cwd-relative path finds nothing and every check
% would skip -- the test would pass vacuously.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

bounds = config_filtering_bounds();

% {label, dataset path, expected [PAR_lo PAR_hi], expected [ph_lo ph_hi] (h),
%  expected panel-C [T4_lo T4_hi] (h), expected panel-E [alpha_lo alpha_hi] (h),
%  expected panel-E [beta_lo beta_hi], expected panel-E fraction with beta > 1}
% Tolerances are generous (2%) -- this pins the BASIS and the rounded numbers,
% not bit-exact reproduction of a Monte Carlo draw.
specs = { ...
    'Figure 4',            fullfile('data','paper','figure_4_simulation.mat'), ...
        [0.06685, 1208], [-3.955, 10.86], [-3.921, -0.323], ...
        [0.05444, 3.661], [0.9283, 997.5], 0.9910; ...
    'Figure 3',            fullfile('data','paper','figure_3_simulation.mat'), ...
        [0.06684,  692.3], [-3.956,  3.415], [-3.918, -0.3188], ...
        [0.05791, 3.665], [0.9257,   9.086], 0.9673 };

results = {};   % {name, passed, detail}
n_skip  = 0;
TOL = 0.02;     % 2% relative

for i = 1:size(specs, 1)
    label = specs{i,1};
    dpath = fullfile(repo_root, specs{i,2});
    if ~exist(dpath, 'file')
        fprintf('SKIP %s: %s not present.\n', label, specs{i,2});
        n_skip = n_skip + 1;
        continue;
    end

    fprintf('Loading %s: %s\n', label, specs{i,2});
    r = load_monte_carlo_results(dpath, 'ApplyPhaseMod', true);

    p4  = r.outputs.phase_change.fT4B;          % degrees
    p3  = r.outputs.phase_change.fT3B;
    pc4 = r.outputs.percentage_change.fT4B;
    pc3 = r.outputs.percentage_change.fT3B;
    PAR = pc3 ./ pc4;

    finite_idx = isfinite(PAR) & PAR > 0 & isfinite(p4) & isfinite(p3);

    %% Basis 1: fT3B phase window ALONE (no PAR filter)
    v_phase = finite_idx & (p3 >= bounds.fT3B_phase_min & p3 <= bounds.fT3B_phase_max);

    par_rng = [min(PAR(v_phase)), max(PAR(v_phase))];
    ph_rng  = [min(p4(v_phase)),  max(p4(v_phase))] / 15;

    results(end+1,:) = {sprintf('%s: PAR range (fT3B window only)', label), ...
        rel_close(par_rng, specs{i,3}, TOL), ...
        sprintf('got [%.4g %.4g], expected [%.4g %.4g]', par_rng, specs{i,3})}; %#ok<SAGROW>

    results(end+1,:) = {sprintf('%s: fT4B phase range (fT3B window only)', label), ...
        abs_close(ph_rng, specs{i,4}, 0.05), ...
        sprintf('got [%.4g %.4g] h, expected [%.4g %.4g] h', ph_rng, specs{i,4})}; %#ok<SAGROW>

    %% Basis 2: FULL filter -- what panel C draws
    v_full = v_phase & (PAR >= bounds.ratio_min & PAR <= bounds.ratio_max);

    t4_rng = [min(p4(v_full)), max(p4(v_full))] / 15;
    t3_rng = [min(p3(v_full)), max(p3(v_full))] / 15;

    results(end+1,:) = {sprintf('%s: panel C T4 phase (full filter)', label), ...
        abs_close(t4_rng, specs{i,5}, 0.05), ...
        sprintf('got [%.4g %.4g] h, expected [%.4g %.4g] h', t4_rng, specs{i,5})}; %#ok<SAGROW>

    % T3's range IS the filter bound, so it must land on it in both datasets.
    results(end+1,:) = {sprintf('%s: panel C T3 phase is the filter bound [-3, 0] h', label), ...
        abs_close(t3_rng, [bounds.fT3B_phase_min, bounds.fT3B_phase_max] / 15, 0.01), ...
        sprintf('got [%.4g %.4g] h', t3_rng)}; %#ok<SAGROW>

    %% The full filter cannot reproduce sentence 1 -- guards against the
    %% plausible-looking wrong basis.
    par_full = [min(PAR(v_full)), max(PAR(v_full))];
    results(end+1,:) = {sprintf('%s: full filter gives PAR [1/3, 3], NOT the quoted range', label), ...
        rel_close(par_full, [bounds.ratio_min, bounds.ratio_max], TOL), ...
        sprintf('got [%.4g %.4g] (this is why sentence 1 uses the phase window alone)', par_full)}; %#ok<SAGROW>

    %% Basis 3: panel E -- the SAMPLED parameters behind the gold points.
    % Same subset as panel C, but read off the inputs rather than the outputs.
    if isfield(r, 'mc_params')
        alpha_deg = r.mc_params.phases.alpha_T3_de_novo_synthesis;
        beta_T4   = r.mc_params.amplitudes.beta_T4_de_novo_synthesis_fold;
    else
        alpha_deg = r.inputs.phases.alpha_T3_de_novo_synthesis;
        beta_T4   = r.inputs.amplitudes.beta_T4_de_novo_synthesis_fold;
    end

    alpha_gold = alpha_deg(v_full) / 15;    % hours
    beta_gold  = beta_T4(v_full);

    alpha_rng = [min(alpha_gold), max(alpha_gold)];
    beta_rng  = [min(beta_gold),  max(beta_gold)];
    frac_gt1  = mean(beta_gold > 1);

    results(end+1,:) = {sprintf('%s: panel E alpha range', label), ...
        abs_close(alpha_rng, specs{i,6}, 0.05), ...
        sprintf('got [%.4g %.4g] h, expected [%.4g %.4g] h', alpha_rng, specs{i,6})}; %#ok<SAGROW>

    % The published claim is alpha within [0, 3.7] h -- pinned directly, since
    % that is the number a reader checks, not the raw min/max.
    results(end+1,:) = {sprintf('%s: panel E alpha lies within [0, 3.7] h', label), ...
        alpha_rng(1) >= 0 && alpha_rng(2) <= 3.7, ...
        sprintf('got [%.4g %.4g] h', alpha_rng)}; %#ok<SAGROW>

    results(end+1,:) = {sprintf('%s: panel E beta range', label), ...
        rel_close(beta_rng, specs{i,7}, TOL), ...
        sprintf('got [%.4g %.4g], expected [%.4g %.4g]', beta_rng, specs{i,7})}; %#ok<SAGROW>

    % "most beta > 1" -- pinned as a fraction so the word "most" stays earned.
    results(end+1,:) = {sprintf('%s: panel E "most" beta > 1 (>=95%%)', label), ...
        frac_gt1 >= 0.95 && abs(frac_gt1 - specs{i,8}) <= 0.01, ...
        sprintf('got %.2f%%, expected %.2f%%', 100*frac_gt1, 100*specs{i,8})}; %#ok<SAGROW>
end

%% Cross-dataset claim: panel C ranges are UNCHANGED, panel A/B upper bounds are not
if size(specs,1) == 2 && exist(fullfile(repo_root, specs{1,2}), 'file') ...
        && exist(fullfile(repo_root, specs{2,2}), 'file')
    % Panel C: both datasets must agree (imposed by the filter, not emergent).
    results(end+1,:) = {'panel C T4 range is the same in both figures', ...
        abs_close(specs{1,5}, specs{2,5}, 0.05), ...
        sprintf('[%.4g %.4g] vs [%.4g %.4g] h', specs{1,5}, specs{2,5})}; %#ok<SAGROW>

    % Panel A/B: the simplified upper bounds must be STRICTLY smaller, which is
    % the substantive claim -- switching off intrathyroidal conversion removes
    % the high-PAR, late-phase tail.
    results(end+1,:) = {'simplified PAR upper bound is lower than the original', ...
        specs{2,3}(2) < specs{1,3}(2) * 0.95, ...
        sprintf('%.4g < %.4g', specs{2,3}(2), specs{1,3}(2))}; %#ok<SAGROW>

    results(end+1,:) = {'simplified fT4B phase upper bound is lower than the original', ...
        specs{2,4}(2) < specs{1,4}(2) * 0.95, ...
        sprintf('%.4g h < %.4g h', specs{2,4}(2), specs{1,4}(2))}; %#ok<SAGROW>

    % Lower bounds agree -- the low end is untouched.
    results(end+1,:) = {'PAR lower bound is unchanged between the two figures', ...
        rel_close(specs{1,3}(1), specs{2,3}(1), 0.01), ...
        sprintf('%.5g vs %.5g', specs{1,3}(1), specs{2,3}(1))}; %#ok<SAGROW>

    % Panel E alpha is unchanged; panel E beta's CEILING collapses. The second
    % is the substantive finding -- with intrathyroidal conversion off, T4 de
    % novo synthesis cannot be driven hard and still land inside a
    % physiological PAR -- so it is pinned as an order-of-magnitude claim
    % rather than a soft inequality.
    results(end+1,:) = {'panel E alpha range is the same in both figures', ...
        abs_close(specs{1,6}, specs{2,6}, 0.05), ...
        sprintf('[%.4g %.4g] vs [%.4g %.4g] h', specs{1,6}, specs{2,6})}; %#ok<SAGROW>

    results(end+1,:) = {'panel E beta ceiling drops by >1 order of magnitude', ...
        specs{2,7}(2) < specs{1,7}(2) / 10, ...
        sprintf('%.4g vs %.4g (%.0fx lower)', specs{2,7}(2), specs{1,7}(2), ...
            specs{1,7}(2)/specs{2,7}(2))}; %#ok<SAGROW>

    results(end+1,:) = {'panel E beta floor is unchanged between the two figures', ...
        rel_close(specs{1,7}(1), specs{2,7}(1), 0.01), ...
        sprintf('%.4g vs %.4g', specs{1,7}(1), specs{2,7}(1))}; %#ok<SAGROW>
end

%% Report
fprintf('\n');
n_pass = 0;
for i = 1:size(results, 1)
    if results{i,2}
        fprintf('  PASS  %s\n', results{i,1});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %s  (%s)\n', results{i,1}, results{i,3});
    end
end

n_fail = size(results,1) - n_pass;
fprintf('\n=== %d passed, %d failed, %d skipped ===\n', n_pass, n_fail, n_skip);

% Fail by THROWING. A bare return exits with status 0 and the runner records a
% pass whatever was printed above.
if n_fail > 0
    error('test_figure_3_ranges:Failed', ...
        '%d quoted-range check(s) failed.', n_fail);
end
fprintf('TEST_FIGURE_3_RANGES: PASS\n');

%% ------------------------------------------------------------------------
function tf = rel_close(got, want, tol)
% Relative comparison, elementwise, for values spanning orders of magnitude.
tf = all(abs(got(:) - want(:)) <= tol * abs(want(:)));
end

function tf = abs_close(got, want, tol_h)
% Absolute comparison in hours -- a phase near 0 makes a relative test useless.
tf = all(abs(got(:) - want(:)) <= tol_h);
end
