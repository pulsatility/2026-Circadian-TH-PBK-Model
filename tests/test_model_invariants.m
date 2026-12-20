% TEST_MODEL_INVARIANTS
% Properties the PBK model must satisfy regardless of what the right answer is.
%
% WHY THIS EXISTS. The rest of the suite checks that data loads and that
% figures come out the right shape. Nothing checks the MODEL. That gap is hard
% to close the usual way, because there is no ground truth to compare against:
% the reason the model exists is that nobody knows what the numbers should be.
% Asserting "fT3B response = 4.71 pM" would just be pinning today's output and
% calling it correct.
%
% The way around the missing oracle is to assert relations that must hold
% between runs, whatever the absolute values turn out to be. Double every
% forcing amplitude and every response magnitude must double; the phases must
% not move at all. That is true of any linear system, so it is checkable
% without knowing a single correct number. Break the linearisation, mis-wire
% the B matrix, or let a unit slip into the amplitude path, and these fail.
%
% Each relation below is stated with the reason it must hold. If one starts
% failing, the model changed in a way that is either a real bug or a
% deliberate departure from linearity -- and either way somebody should
% notice, which is the whole point.
%
% NO STORED DATA. These tests build the model from initialize_pbk_model and
% need neither data/paper/ nor tests/fixtures/. They are the only tests in the
% suite that run anywhere, on any clone, with nothing downloaded.
%
% Runtime is dominated by the steady-state solve, so the state space is built
% ONCE and reused by every check below.
%
% Usage:
%   run('tests/test_model_invariants.m')

clc;
fprintf('=== Model invariants (metamorphic + limit cases) ===\n\n');


% Anchor to the repo root: run() sets cwd to this script's own folder.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

%% Build the model once -- the steady-state solve is the expensive part.
fprintf('Setting up model (steady-state solve, ~30 s)...\n');
[param, y0] = initialize_pbk_model();
fsolve_opts = optimoptions('fsolve', 'Display', 'off');
[A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices( ...
    param, y0, fsolve_opts, 'SimulateSteadyState', true, 'SimulationDays', 100);
cfg = config_pbk_analysis();
w_circ = cfg.bode.circadian_frequency;
fprintf('  done. A is %dx%d, C is %dx%d\n\n', size(A,1), size(A,2), size(C,1), size(C,2));

% A representative forcing: five unit fold-amplitudes and five phases. The
% specific values do not matter -- every check below compares one run against
% another run of the SAME model, so any non-degenerate input works.
base_betas  = [1.0, 1.0, 1.0, 1.0, 1.0];
base_alphas = [10, 20, 30, 40, 50, 60, 70, 80];

    function [mag, phase] = bode_at_circadian(betas, alphas, y_ss, param, A, C, D, w_circ)
        % Response magnitude and phase of every output at the circadian
        % frequency, for one set of forcing amplitudes and phases.
        %
        % Every dependency is passed in. A local function in a SCRIPT has its
        % own workspace and cannot see the script's variables -- unlike a
        % nested function inside a .m function file, which can. Relying on
        % that fails at the first call with "Unrecognized function or
        % variable 'y_ss'".
        B = create_B_matrix(y_ss, param, ...
            betas(1), betas(2), betas(3), betas(4), betas(5), ...
            alphas(1), alphas(2), alphas(3), alphas(4), ...
            alphas(5), alphas(6), alphas(7), alphas(8));
        sys = ss(A, B, C, D);
        [mag, phase, ~] = bode(sys, w_circ);
        mag   = squeeze(mag);
        phase = squeeze(phase);
    end

% Results accumulate here. A local function in a SCRIPT cannot see or modify
% the script's variables (unlike a nested function in a .m function file), so
% check() returns its verdict and the caller records it, rather than updating
% a counter directly. Getting this wrong fails at the first failing assertion
% with "Unrecognized function or variable 'n_fail'" -- which is how it was
% caught: invariant 1 failed, and the reporting failed with it.
results = struct('name', {}, 'passed', {}, 'detail', {});

    function ok = check_(name, condition, detail)
        ok = logical(condition);
        if ok
            fprintf('  ✓ %s\n', name);
        else
            fprintf('  ✗ %s\n      %s\n', name, detail);
        end
    end

%% Invariant 1: no growing modes, and the conserved modes stay conserved.
%
% A PBK model whose linearisation has a growing mode has no meaningful steady
% state and no meaningful frequency response -- bode() would still return
% numbers, and every figure built on them would be garbage that looks
% plausible. A parameter edit that breaks this should fail loudly here rather
% than silently downstream.
fprintf('1. Stability (A is Hurwitz on its non-conserved subspace)\n');
eigenvalues = eig(A);
max_real = max(real(eigenvalues));

% A has THREE exact zero eigenvalues and rank 54 of 57. That is physical, not
% a defect: states 54-57 are the TBG-bound pools (XTBGB/T/RB/L), and TBG is
% neither synthesised nor cleared in this model -- it only redistributes
% between compartments. Total TBG is therefore conserved, and a conserved
% quantity is exactly a zero eigenvalue. The same holds for the other two
% binding proteins.
%
% So the assertion is NOT "all eigenvalues are negative" -- that would fail on
% a correct model, which is how this was found. It is: nothing has a POSITIVE
% real part (no growing mode), and the number of zero modes stays at three. If
% a fourth appears, something that should decay has stopped decaying.
%
% The tolerance is set by floating-point noise in eig() on a 57x57 matrix
% whose nonzero eigenvalues span ~10 orders of magnitude; the observed zeros
% come out at ~1e-17.
stability_tol = 1e-12;
n_zero = sum(abs(real(eigenvalues)) < stability_tol);
results(end+1) = struct('name', 'A is Hurwitz on its non-conserved subspace', ...
    'passed', check_('no eigenvalue has a POSITIVE real part', ...
        max_real < stability_tol, ...
        sprintf('max real part = %.6e (tolerance %.1e)', max_real, stability_tol)), ...
    'detail', '');
results(end+1) = struct('name', 'exactly 3 conserved modes', ...
    'passed', check_('exactly 3 eigenvalues are zero (the TBG pools)', ...
        n_zero == 3, ...
        sprintf('found %d zero eigenvalues, expected 3', n_zero)), ...
    'detail', '');
decaying = real(eigenvalues(abs(real(eigenvalues)) >= stability_tol));
slowest = max(decaying);
fprintf('     %d conserved modes (zero), %d decaying\n', n_zero, numel(decaying));
fprintf('     slowest decaying mode: %.4e /s  (tau = %.1f days)\n\n', ...
    slowest, -1/(slowest * 86400));

%% Invariant 2: zero forcing produces zero response.
%
% With every amplitude at zero the B matrix is all zeros, so the system is
% never driven away from steady state. Any nonzero response means something
% is injecting signal that does not come from the forcing -- a stray constant
% or a mis-indexed B entry.
fprintf('2. Zero forcing -> zero response\n');
[mag_zero, ~] = bode_at_circadian([0 0 0 0 0], base_alphas, y_ss, param, A, C, D, w_circ);
results(end+1) = struct('name', 'zero forcing', 'passed', check_('response magnitude is exactly zero', ...
    all(mag_zero == 0), ...
    sprintf('max |response| = %.6e (must be 0)', max(abs(mag_zero)))), 'detail', '');
fprintf('\n');

%% Invariant 3 (metamorphic): scaling amplitude scales the response.
%
% THE CENTRAL CHECK. B is exactly linear in the five fold-amplitudes (see
% create_B_matrix: each beta multiplies a reference rate, and the results are
% summed as phasors), and ss()/bode() are linear in B. So scaling every
% amplitude by k must scale every response magnitude by exactly k, and must
% leave every phase unchanged -- the phases come from the alphas and the
% system dynamics, neither of which k touches.
%
% This is what catches a unit error or a stray nonlinearity in the amplitude
% path: such a bug changes the RATIO between the two runs, which no amount of
% not knowing the right answer can hide.
fprintf('3. Amplitude scaling (metamorphic)\n');
[mag_1, phase_1] = bode_at_circadian(base_betas, base_alphas, y_ss, param, A, C, D, w_circ);
k = 3.7;   % arbitrary, deliberately not a round number
[mag_k, phase_k] = bode_at_circadian(k * base_betas, base_alphas, y_ss, param, A, C, D, w_circ);

% RELATIVE tolerance, not absolute. bode() solves a 57x57 system whose
% eigenvalues span ~10 orders of magnitude (1e-6 down to 1e-16), so the
% conditioning puts a floor of ~1e-8 on agreement between two runs. An
% absolute 1e-9 threshold fails on a correct model -- which it did on the
% first run of this test. The relation being checked is exactness in EXACT
% arithmetic; the tolerance only has to be tight enough to catch a real
% nonlinearity, and a genuine unit error or missing factor moves these
% ratios by percent, not by 1e-8.
LINEARITY_TOL = 1e-6;
% Phase is already a bounded quantity in degrees, so an absolute tolerance is
% the meaningful one -- a relative test would blow up near zero phase.
PHASE_TOL_DEG = 1e-4;

mag_ratio = mag_k ./ mag_1;
mag_err   = max(abs(mag_ratio - k) / k);
results(end+1) = struct('name', 'magnitude scaling', 'passed', check_(sprintf('magnitude scales by exactly k (k = %.1f)', k), ...
    mag_err < LINEARITY_TOL, ...
    sprintf('max relative |ratio-k|/k = %.3e (tol %.0e) over %d outputs', mag_err, LINEARITY_TOL, numel(mag_ratio))), 'detail', '');

% Phase error is absolute (degrees) -- a phase is already a bounded quantity,
% so a relative tolerance would be meaningless near zero.
phase_err = max(abs(phase_k - phase_1));
results(end+1) = struct('name', 'phase invariance', 'passed', check_('phase is unchanged by amplitude scaling', ...
    phase_err < PHASE_TOL_DEG, ...
    sprintf('max |phase shift| = %.3e deg (tol %.0e)', phase_err, PHASE_TOL_DEG)), 'detail', '');
fprintf('\n');

%% Invariant 4 (metamorphic): superposition across forcing channels.
%
% Driving channel 1 alone, then channel 2 alone, then both together, the
% complex responses of the two single-channel runs must sum to the response
% of the combined run. This is superposition, and it is the property that
% justifies analysing each process's contribution separately -- which is
% exactly what Figures 3-7 do. If it fails, those figures' premise fails.
%
% Compared in the complex plane, because magnitudes alone do not add.
fprintf('4. Superposition across channels (metamorphic)\n');
only_1 = [1 0 0 0 0];
only_2 = [0 1 0 0 0];
both   = only_1 + only_2;

[m1, p1] = bode_at_circadian(only_1, base_alphas, y_ss, param, A, C, D, w_circ);
[m2, p2] = bode_at_circadian(only_2, base_alphas, y_ss, param, A, C, D, w_circ);
[mb, pb] = bode_at_circadian(both,   base_alphas, y_ss, param, A, C, D, w_circ);

z1 = m1 .* exp(1i * deg2rad(p1));
z2 = m2 .* exp(1i * deg2rad(p2));
zb = mb .* exp(1i * deg2rad(pb));

% Relative error, since the outputs span several orders of magnitude.
super_err = max(abs(z1 + z2 - zb) ./ max(abs(zb), eps));
results(end+1) = struct('name', 'superposition', 'passed', check_('response(A+B) = response(A) + response(B)', ...
    super_err < LINEARITY_TOL, ...
    sprintf('max relative error = %.3e (tol %.0e)', super_err, LINEARITY_TOL)), 'detail', '');
fprintf('\n');

%% Invariant 5: low-frequency response approaches the DC gain.
%
% As frequency goes to zero the system has time to fully equilibrate, so the
% response must approach the static gain -C*A^-1*B. This is an exact analytic
% result, not a stored number, and it checks that the frequency-domain path
% agrees with the state-space matrices it was built from.
fprintf('5. Low-frequency limit -> DC gain\n');
B_base = create_B_matrix(y_ss, param, ...
    base_betas(1), base_betas(2), base_betas(3), base_betas(4), base_betas(5), ...
    base_alphas(1), base_alphas(2), base_alphas(3), base_alphas(4), ...
    base_alphas(5), base_alphas(6), base_alphas(7), base_alphas(8));
sys_base = ss(A, B_base, C, D);

% A is singular by design (the three conserved TBG modes), so A\B_base warns
% about conditioning. The warning is expected and the result is still usable:
% B_base has no component along the null space, so the solve is well-posed on
% the subspace that matters. Silenced deliberately, and restored straight
% after, so a REAL conditioning problem elsewhere still surfaces.
warn_state = warning('off', 'MATLAB:nearlySingularMatrix');
cleanup_warn = onCleanup(@() warning(warn_state));
dc_analytic = -C * (A \ B_base);           % static gain, exact
[mag_lf, phase_lf, ~] = bode(sys_base, 1e-12);   % effectively DC
z_lf = squeeze(mag_lf) .* exp(1i * deg2rad(squeeze(phase_lf)));

dc_err = max(abs(z_lf - dc_analytic) ./ max(abs(dc_analytic), eps));
results(end+1) = struct('name', 'DC gain', 'passed', check_('bode at w->0 matches -C*A^-1*B', ...
    dc_err < 1e-6, ...
    sprintf('max relative error = %.3e', dc_err)), 'detail', '');
fprintf('\n');

%% Invariant 6: PHASE_MOD's contract.
%
% PHASE_MOD forces phases into [-180, 180] and folds about +/-90, so a phase
% and its antiphase map to the same value: 179.9 -> -0.1. This is DELIBERATE
% and correct for this model, not a wrapping bug.
%
% The model pairs T3 and T4 phases as antiphase partners --
% generate_monte_carlo_parameters builds alpha_T4 as
% PHASE_MOD(alpha_T3 - 180) -- so treating a direction and its opposite as
% equivalent is the intended semantics. A standard mod-360 wrap would be the
% WRONG operation here.
%
% The one thing to know when calling it: folding makes it non-idempotent, so
% it must be applied exactly once. Every call site already handles this. The
% figure generators branch on how they were given their data -- a filename
% means load_monte_carlo_results already applied it, so they skip their own
% pass; a struct means they apply it themselves. select_figure9_samples calls
% the loader without ApplyPhaseMod and applies it manually for the same
% reason. Nothing double-applies it.
%
% These checks pin that behaviour so a future edit is deliberate. They are NOT
% a claim that the function should be changed.

fprintf('6. PHASE_MOD contract (deliberate antiphase fold -- see comment)\n');
probe = [-720 -540.5 -360 -270 -180 -179.9 -90 -0.001 0 0.001 ...
           90 179.9 180 180.1 270 360 540.5 720 1080];
once  = arrayfun(@PHASE_MOD, probe);
twice = arrayfun(@PHASE_MOD, once);

results(end+1) = struct('name', 'PHASE_MOD range', ...
    'passed', check_('output lies in [-180, 180]', ...
        all(once >= -180 & once <= 180), ...
        sprintf('out-of-range: %s', mat2str(once(once < -180 | once > 180)))), ...
    'detail', '');

unstable = probe(once ~= twice);
% Non-idempotence is a consequence of the fold, not a defect. Pinned so that a
% change to the branch structure shows up here.
results(end+1) = struct('name', 'PHASE_MOD fold behaviour is unchanged', ...
    'passed', check_('exactly 3 probe values change on a second application', ...
        numel(unstable) == 3, ...
        sprintf('changed: %s (expected 3 values)', mat2str(unstable))), ...
    'detail', '');
fprintf('     not idempotent at: %s\n', mat2str(unstable));

% The fold, stated as an equation so the intent is unambiguous.
folded_ok = abs(PHASE_MOD(179.9) - (-0.1)) < 1e-9 && ...
            abs(PHASE_MOD(-179.9) - ( 0.1)) < 1e-9;
results(end+1) = struct('name', 'PHASE_MOD folds about +/-90', ...
    'passed', check_('179.9 -> -0.1 and -179.9 -> +0.1 (mod-180 fold)', ...
        folded_ok, ...
        sprintf('got %.4f and %.4f', PHASE_MOD(179.9), PHASE_MOD(-179.9))), ...
    'detail', '');
fprintf('\n');

%% Summary
n_pass = sum([results.passed]);
n_fail = sum(~[results.passed]);
fprintf('==========================================\n');
fprintf('  passed: %d\n', n_pass);
fprintf('  failed: %d\n', n_fail);
if n_fail > 0
    fprintf('  failing: %s\n', strjoin({results(~[results.passed]).name}, ', '));
end
fprintf('==========================================\n');

if n_fail > 0
    error('testModelInvariants:failed', ...
        '%d model invariant(s) failed -- see the output above.', n_fail);
end
fprintf('\nAll model invariants hold.\n');
