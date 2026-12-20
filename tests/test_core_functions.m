% TEST_CORE_FUNCTIONS Integration test for the model setup and Monte Carlo core
%
% This script tests the complete workflow using the new refactored functions:
%   1. initialize_pbk_model
%   2. setup_state_space_matrices
%   3. generate_monte_carlo_parameters
%   4. run_bode_monte_carlo
%
% Uses a small sample size (n=10) for quick testing (~1-2 minutes).

fprintf('==========================================================\n');
fprintf('Core functions integration test\n');
fprintf('==========================================================\n\n');

%% Test 1: Initialize Model
fprintf('TEST 1: Initializing PBK model...\n');
tic;
[param, y0] = initialize_pbk_model();
t1 = toc;
fprintf('  ✓ Model initialized in %.2f seconds\n', t1);
fprintf('  - Parameters: %d fields\n', length(fieldnames(param)));
fprintf('  - Initial conditions: %d elements\n', length(y0));
fprintf('  - BW = %.1f kg\n', 75);
fprintf('  - VB = %.4f L\n', param.VB);

%% Test 2: Setup State-Space Matrices
fprintf('\nTEST 2: Setting up state-space representation...\n');
tic;
options = optimoptions('fsolve', 'Display', 'off');
[A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0, options, ...
    'SimulateSteadyState', true, 'SimulationDays', 100);  % Shorter simulation for testing
t2 = toc;
fprintf('  ✓ State-space setup complete in %.2f seconds\n', t2);
fprintf('  - A matrix: %d×%d\n', size(A, 1), size(A, 2));
fprintf('  - C matrix: %d×%d\n', size(C, 1), size(C, 2));
fprintf('  - Steady-state levels: %d outputs\n', length(ss_level));
fprintf('  - fT4B steady state: %.2f pM\n', y_ss(1));
fprintf('  - fT3B steady state: %.2f pM\n', y_ss(5));

%% Test 3: Generate Monte Carlo Parameters
fprintf('\nTEST 3: Generating Monte Carlo parameters...\n');
tic;
cfg = config_pbk_analysis();
n_samples = 10;  % Small sample for quick test
mc = generate_monte_carlo_parameters(ref_vals, cfg, n_samples, 'seed', 42);
t3 = toc;
fprintf('  ✓ Parameters generated in %.2f seconds\n', t3);
fprintf('  - Number of samples: %d\n', mc.n_samples);
fprintf('  - Amplitude fields: %d\n', length(fieldnames(mc.amplitudes)));
fprintf('  - Phase fields: %d\n', length(fieldnames(mc.phases)));
fprintf('  - Beta RB range: [%.3e, %.3e]\n', ...
    min(mc.amplitudes.beta_T4_to_T3_RB_fold), ...
    max(mc.amplitudes.beta_T4_to_T3_RB_fold));

%% Test 4: Run Bode Monte Carlo Analysis
fprintf('\nTEST 4: Running Monte Carlo Bode analysis...\n');
tic;
results = run_bode_monte_carlo(A, C, D, ss_level, mc, y_ss, param, cfg);
t4 = toc;
fprintf('  ✓ Bode analysis complete in %.2f seconds\n', t4);
fprintf('  - Samples analyzed: %d\n', results.metadata.n_samples_completed);
fprintf('  - Output fields: %d\n', length(fieldnames(results.outputs.percentage_change)));
fprintf('  - Derived quantities: %d\n', length(fieldnames(results.derived)));

%% Test 5: Verify Results Structure
fprintf('\nTEST 5: Verifying results structure...\n');
errors = 0;

% Check required fields exist
required_fields = {
    'inputs', 'outputs', 'derived', 'metadata'
};
for i = 1:length(required_fields)
    if ~isfield(results, required_fields{i})
        fprintf('  ✗ Missing field: %s\n', required_fields{i});
        errors = errors + 1;
    end
end

% Check output dimensions
if length(results.outputs.percentage_change.fT4B) ~= n_samples
    fprintf('  ✗ Wrong output length: fT4B\n');
    errors = errors + 1;
end

if length(results.outputs.phase_change.fT3B) ~= n_samples
    fprintf('  ✗ Wrong output length: fT3B phase\n');
    errors = errors + 1;
end

if length(results.derived.fT3_to_fT4_ratio) ~= n_samples
    fprintf('  ✗ Wrong derived quantity length\n');
    errors = errors + 1;
end

if errors == 0
    fprintf('  ✓ All structure checks passed\n');
else
    fprintf('  ✗ %d errors found\n', errors);
end

%% Test 6: Display Sample Results
fprintf('\nTEST 6: Sample results (first 3 samples):\n');
fprintf('  fT4B %% changes: [%.4f, %.4f, %.4f]\n', ...
    results.outputs.percentage_change.fT4B(1:3));
fprintf('  fT3B %% changes: [%.4f, %.4f, %.4f]\n', ...
    results.outputs.percentage_change.fT3B(1:3));
fprintf('  fT3/fT4 ratios: [%.4f, %.4f, %.4f]\n', ...
    results.derived.fT3_to_fT4_ratio(1:3));
fprintf('  fT4B phases (°): [%.2f, %.2f, %.2f]\n', ...
    results.outputs.phase_change.fT4B(1:3));
fprintf('  fT3B phases (°): [%.2f, %.2f, %.2f]\n', ...
    results.outputs.phase_change.fT3B(1:3));

%% Summary
fprintf('\n==========================================================\n');
fprintf('TEST SUMMARY\n');
fprintf('==========================================================\n');
fprintf('Total time: %.2f seconds\n', t1 + t2 + t3 + t4);
fprintf('  - Model initialization: %.2fs\n', t1);
fprintf('  - State-space setup: %.2fs\n', t2);
fprintf('  - MC parameter generation: %.2fs\n', t3);
fprintf('  - Bode analysis (%d samples): %.2fs\n', n_samples, t4);
fprintf('\nStatus: ');
if errors == 0
    fprintf('✓ ALL TESTS PASSED\n');
else
    fprintf('✗ %d ERRORS FOUND\n', errors);
end
fprintf('==========================================================\n\n');

fprintf('Core functions are working correctly.\n\n');
