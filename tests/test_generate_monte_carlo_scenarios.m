% Test script for updated generate_monte_carlo_parameters.m
% Tests both scenarios and custom parameter control

clear; clc;

fprintf('=== Testing generate_monte_carlo_parameters scenarios ===\n\n');

%% Setup
cfg = config_pbk_analysis();
[param, y0] = initialize_pbk_model();
[~, ~, ~, ~, ref_values, ~] = setup_state_space_matrices(param, y0, cfg);

n_test = 100;  % Small sample for testing

%% Test 1: Default scenario (extrathyroidal_only)
fprintf('Test 1: Default scenario (extrathyroidal_only)\n');
fprintf('-----------------------------------------------\n');
mc1 = generate_monte_carlo_parameters(ref_values, cfg, n_test);

assert(all(mc1.amplitudes.beta_T3_de_novo_synthesis_fold == 0), ...
    'T3 de novo should be zero');
assert(all(mc1.amplitudes.beta_T4_de_novo_synthesis_fold == 0), ...
    'T4 de novo should be zero');
assert(all(mc1.amplitudes.beta_T4_to_T3_intrathyroidal_fold == 0), ...
    'Intrathyroidal should be zero');
assert(all(mc1.amplitudes.beta_T4_to_T3_RB_fold > 0), ...
    'Extrathyroidal should be non-zero');

fprintf('✓ All assertions passed\n\n');

%% Test 2: Figure 4 scenario
fprintf('Test 2: Figure 4 scenario\n');
fprintf('-------------------------\n');
mc2 = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'scenario', 'figure4');

assert(all(mc2.amplitudes.beta_T3_de_novo_synthesis_fold == 1), ...
    'T3 de novo should be fixed at 1');
assert(all(mc2.amplitudes.beta_T4_de_novo_synthesis_fold > 0), ...
    'T4 de novo should be non-zero');
assert(all(mc2.amplitudes.beta_T4_to_T3_intrathyroidal_fold > 0), ...
    'Intrathyroidal should be non-zero');
assert(all(mc2.amplitudes.beta_T4_to_T3_RB_fold == 0), ...
    'Extrathyroidal should be zero');
assert(all(mc2.phases.alpha_T3_de_novo_synthesis == mc2.phases.alpha_T3_intrathyroidal), ...
    'De novo and intrathyroidal phases should be coupled');

fprintf('✓ All assertions passed\n\n');

%% Test 3: Figure 5 scenario
fprintf('Test 3: Figure 5 scenario\n');
fprintf('-------------------------\n');
mc3 = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'scenario', 'figure5');

assert(all(mc3.amplitudes.beta_T3_de_novo_synthesis_fold == 1), ...
    'T3 de novo should be fixed at 1');
assert(all(mc3.amplitudes.beta_T4_de_novo_synthesis_fold > 0), ...
    'T4 de novo should be non-zero');
assert(all(mc3.amplitudes.beta_T4_to_T3_intrathyroidal_fold > 0), ...
    'Intrathyroidal should be non-zero');
assert(all(mc3.amplitudes.beta_T4_to_T3_RB_fold == 0), ...
    'Extrathyroidal should be zero');
assert(~all(mc3.phases.alpha_T3_de_novo_synthesis == mc3.phases.alpha_T3_intrathyroidal), ...
    'De novo and intrathyroidal phases should be independent');

fprintf('✓ All assertions passed\n\n');

%% Test 4: Figure 6 scenario
fprintf('Test 4: Figure 6 scenario\n');
fprintf('-------------------------\n');
mc4 = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'scenario', 'figure6');

assert(all(mc4.amplitudes.beta_T3_de_novo_synthesis_fold == 1), ...
    'T3 de novo should be fixed at 1');
assert(all(mc4.amplitudes.beta_T4_de_novo_synthesis_fold > 0), ...
    'T4 de novo should be non-zero');
assert(all(mc4.amplitudes.beta_T4_to_T3_intrathyroidal_fold > 0), ...
    'Intrathyroidal should be non-zero');
assert(all(mc4.amplitudes.beta_T4_to_T3_RB_fold > 0), ...
    'Extrathyroidal should be non-zero');

fprintf('✓ All assertions passed\n\n');

%% Test 5: Custom beta control
fprintf('Test 5: Custom beta control\n');
fprintf('----------------------------\n');
mc5 = generate_monte_carlo_parameters(ref_values, cfg, n_test, ...
    'beta_T3_de_novo_type', 'fixed', ...
    'beta_T3_de_novo_value', 0.5);

assert(all(mc5.amplitudes.beta_T3_de_novo_synthesis_fold == 0.5), ...
    'T3 de novo should be fixed at 0.5');

fprintf('✓ All assertions passed\n\n');

%% Test 6: Custom phase ranges
fprintf('Test 6: Custom phase ranges\n');
fprintf('---------------------------\n');
mc6 = generate_monte_carlo_parameters(ref_values, cfg, n_test, ...
    'phase_de_novo_range', [0 90], ...
    'phase_intrathyroidal_range', [-90 0], ...
    'phase_extrathyroidal_range', [90 180]);

assert(all(mc6.phases.alpha_T3_de_novo_synthesis >= 0 & ...
           mc6.phases.alpha_T3_de_novo_synthesis <= 90), ...
    'De novo phase should be in [0, 90]');
assert(all(mc6.phases.alpha_T3_intrathyroidal >= -90 & ...
           mc6.phases.alpha_T3_intrathyroidal <= 0), ...
    'Intrathyroidal phase should be in [-90, 0]');
assert(all(mc6.phases.alpha_T3_RB >= 90 & ...
           mc6.phases.alpha_T3_RB <= 180), ...
    'Extrathyroidal phase should be in [90, 180]');

fprintf('✓ All assertions passed\n\n');

%% Test 7: Reproducibility with seed
fprintf('Test 7: Reproducibility with seed\n');
fprintf('----------------------------------\n');
mc7a = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'seed', 42);
mc7b = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'seed', 42);

assert(all(mc7a.amplitudes.beta_T4_to_T3_RB_fold == mc7b.amplitudes.beta_T4_to_T3_RB_fold), ...
    'Same seed should produce identical results');

fprintf('✓ All assertions passed\n\n');

%% Test 8: figure3 scenario (Figure 3)
% Pins the simplification: exactly ONE swept amplitude (T4 de novo) and ONE
% phase. Intrathyroidal is off, which is what collapses Figure 4's panels E/F
% into a single alpha-vs-beta panel -- if this regresses, that panel silently
% becomes a divide-by-zero or a flat line.
fprintf('Test 8: figure3 scenario\n');
fprintf('----------------------------------\n');
mc8 = generate_monte_carlo_parameters(ref_values, cfg, n_test, 'scenario', 'figure3');

assert(all(mc8.amplitudes.beta_T4_to_T3_intrathyroidal_fold == 0), ...
    'figure3: intrathyroidal conversion must not oscillate');
assert(all(mc8.amplitudes.beta_T4_to_T3_RB_fold == 0) && ...
       all(mc8.amplitudes.beta_T4_to_T3_liver_fold == 0), ...
    'figure3: extrathyroidal conversion must not oscillate');
assert(all(mc8.amplitudes.beta_T3_de_novo_synthesis_fold == 1), ...
    'figure3: T3 de novo should be fixed at 1');
assert(all(mc8.amplitudes.beta_T4_de_novo_synthesis_fold > 0), ...
    'figure3: T4 de novo must be the swept (non-zero) amplitude');
assert(isequal(mc8.phases.alpha_T3_de_novo_synthesis, mc8.phases.alpha_T3_intrathyroidal), ...
    'figure3: de novo and intrathyroidal phases must be coupled (single phase)');

% The existing four scenarios must be untouched by the addition above.
mc8_f3 = generate_monte_carlo_parameters(ref_values, cfg, n_test, ...
    'scenario', 'figure4', 'seed', 123);
assert(all(mc8_f3.amplitudes.beta_T4_to_T3_intrathyroidal_fold > 0), ...
    'figure4 must still sweep intrathyroidal conversion');

fprintf('✓ All assertions passed\n\n');

%% Summary
fprintf('===========================================\n');
fprintf('All tests passed successfully!\n');
fprintf('===========================================\n');
fprintf('\nKey features verified:\n');
fprintf('  ✓ Scenario presets (extrathyroidal_only, figure4, figure3, figure5, figure6)\n');
fprintf('  ✓ figure3: one swept beta, one phase, no intrathyroidal\n');
fprintf('  ✓ De novo-intrathyroidal phase coupling (figure4)\n');
fprintf('  ✓ Extrathyroidal on/off control\n');
fprintf('  ✓ Custom beta amplitude control\n');
fprintf('  ✓ Independent phase range control\n');
fprintf('  ✓ Reproducibility with seed\n');
fprintf('  ✓ All phase ranges work independently\n');
