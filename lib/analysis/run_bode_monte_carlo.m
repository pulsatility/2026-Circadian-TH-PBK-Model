function results = run_bode_monte_carlo(A, C, D, steady_state_level, mc_params, y_ss, param, cfg)
% RUN_BODE_MONTE_CARLO Perform Monte Carlo Bode analysis for circadian rhythms
%
% Executes Bode analysis for each Monte Carlo parameter set to determine
% frequency response of thyroid hormone levels to circadian oscillations in
% synthesis and conversion processes.
%
% Syntax:
%   results = run_bode_monte_carlo(A, C, D, ss_level, mc_params, y_ss, param, cfg)
%
% Inputs:
%   A - State-space A matrix (46×46) from setup_state_space_matrices
%   C - State-space C matrix (10×46) from setup_state_space_matrices
%   D - State-space D matrix (scalar) from setup_state_space_matrices
%   steady_state_level - Baseline concentrations (10×1)
%   mc_params - Monte Carlo parameters from generate_monte_carlo_parameters
%   y_ss - Steady-state vector (46×1)
%   param - Model parameters from initialize_pbk_model
%   cfg - Configuration from config_pbk_analysis
%
% Outputs:
%   results - Struct with fields:
%       .inputs - Copy of mc_params for traceability
%       .outputs - Struct with:
%           .percentage_change - Struct with fields for each output
%           .phase_change - Struct with fields for each output (degrees)
%       .derived - Struct with calculated ratios
%       .metadata - Struct with timestamp, config, etc.
%
% Output Fields (in .outputs.percentage_change and .outputs.phase_change):
%   fT4B, fT3B, fT4T, fT3T, TotalT4B, TotalT3B, T4RBT, T3RBT, T4LT, T3LT
%
% Derived Fields (in .derived):
%   fT3_to_fT4_ratio - Ratio of fT3B to fT4B percentage changes
%   T3_to_T4_RB_ratio - Ratio of T3RBT to T4RBT percentage changes
%   T3_to_T4_liver_ratio - Ratio of T3LT to T4LT percentage changes
%   T3_to_T4_total_B_ratio - Ratio of total T3 to total T4 in plasma
%
% Performance Notes:
%   - Progress printed every cfg.randomization.print_interval samples
%   - Runtime is linear in the sample count; the printed ETA is reliable
%
% Examples:
%   % Full workflow
%   [param, y0] = initialize_pbk_model();
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0);
%   cfg = config_pbk_analysis();
%   mc = generate_monte_carlo_parameters(ref_vals, cfg, 10000);
%   results = run_bode_monte_carlo(A, C, D, ss_level, mc, y_ss, param, cfg);
%
% See also: generate_monte_carlo_parameters, create_B_matrix, bode

fprintf('\n=== Starting Monte Carlo Bode Analysis ===\n');
fprintf('Number of samples: %d\n', mc_params.n_samples);
fprintf('Circadian frequency: %.6e rad/s (24h period)\n', cfg.bode.circadian_frequency);

n = mc_params.n_samples;
t_start = tic;

%% Preallocate Result Arrays for Speed
% Percentage changes (magnitude of response / steady-state level)
pct_fT4B = zeros(1, n);
pct_fT3B = zeros(1, n);
pct_fT4T = zeros(1, n);
pct_fT3T = zeros(1, n);
pct_TotalT4B = zeros(1, n);
pct_TotalT3B = zeros(1, n);
pct_T4RBT = zeros(1, n);
pct_T3RBT = zeros(1, n);
pct_T4LT = zeros(1, n);
pct_T3LT = zeros(1, n);

% Phase changes (in degrees)
phase_fT4B = zeros(1, n);
phase_fT3B = zeros(1, n);
phase_fT4T = zeros(1, n);
phase_fT3T = zeros(1, n);
phase_TotalT4B = zeros(1, n);
phase_TotalT3B = zeros(1, n);
phase_T4RBT = zeros(1, n);
phase_T3RBT = zeros(1, n);
phase_T4LT = zeros(1, n);
phase_T3LT = zeros(1, n);

%% Main Monte Carlo Loop
for i = 1:n
    % Progress reporting
    if mod(i, cfg.randomization.print_interval) == 0
        elapsed = toc(t_start);
        samples_per_sec = i / elapsed;
        eta_sec = (n - i) / samples_per_sec;
        fprintf('[%d/%d samples] %.1f%% done | elapsed: %.0fs | ETA: %.0fs\n', ...
            i, n, 100*i/n, elapsed, eta_sec);
    end

    % Create B matrix for this parameter set
    B = create_B_matrix(y_ss, param, ...
        mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold(i), ...
        mc_params.amplitudes.beta_T4_de_novo_synthesis_fold(i), ...
        mc_params.amplitudes.beta_T3_de_novo_synthesis_fold(i), ...
        mc_params.amplitudes.beta_T4_to_T3_RB_fold(i), ...
        mc_params.amplitudes.beta_T4_to_T3_liver_fold(i), ...
        mc_params.phases.alpha_T3_de_novo_synthesis(i), ...
        mc_params.phases.alpha_T4_de_novo_synthesis(i), ...
        mc_params.phases.alpha_T3_intrathyroidal(i), ...
        mc_params.phases.alpha_T4_intrathyroidal(i), ...
        mc_params.phases.alpha_T3_RB(i), ...
        mc_params.phases.alpha_T4_RB(i), ...
        mc_params.phases.alpha_T3_liver(i), ...
        mc_params.phases.alpha_T4_liver(i));

    % Create state-space system
    sys = ss(A, B, C, D);

    % Compute Bode response at circadian frequency
    [mag_A, phase_A, ~] = bode(sys, cfg.bode.circadian_frequency);

    % mag_A is the absolute peak deviation from steady state. NOT a per-unit
    % gain: create_B_matrix builds B from the SAMPLED beta_* values, so the
    % input scaling is already folded in. Normalizing by the steady-state
    % level therefore yields (peak - mesor)/mesor -- the output signal's
    % relative AMPLITUDE, not the system's magnitude |H(jw)|. See the
    % terminology note in docs/FIGURE_GENERATION_ARCHITECTURE.md; it is why
    % Figures 6C/F and 7C/F label these axes "amplitude" while Figure 10's
    % frequency sweep labels its y axis "magnitude".
    absolute_change = mag_A;
    percentage_change = absolute_change ./ steady_state_level;

    % Store results
    pct_fT4B(i) = percentage_change(1);
    pct_fT3B(i) = percentage_change(2);
    pct_fT4T(i) = percentage_change(3);
    pct_fT3T(i) = percentage_change(4);
    pct_TotalT4B(i) = percentage_change(5);
    pct_TotalT3B(i) = percentage_change(6);
    pct_T4RBT(i) = percentage_change(7);
    pct_T3RBT(i) = percentage_change(8);
    pct_T4LT(i) = percentage_change(9);
    pct_T3LT(i) = percentage_change(10);

    phase_fT4B(i) = phase_A(1);
    phase_fT3B(i) = phase_A(2);
    phase_fT4T(i) = phase_A(3);
    phase_fT3T(i) = phase_A(4);
    phase_TotalT4B(i) = phase_A(5);
    phase_TotalT3B(i) = phase_A(6);
    phase_T4RBT(i) = phase_A(7);
    phase_T3RBT(i) = phase_A(8);
    phase_T4LT(i) = phase_A(9);
    phase_T3LT(i) = phase_A(10);
end

total_time = toc(t_start);
fprintf('\nMonte Carlo analysis complete!\n');
fprintf('Total time: %.1f seconds (%.2f samples/sec)\n', total_time, n/total_time);

%% Package Results
results = package_results(n);

    % Nested function to package results (avoids code duplication)
    function res = package_results(n_completed)
        res = struct();

        % Store input parameters for traceability
        res.inputs = mc_params;

        % Outputs - percentage changes
        res.outputs.percentage_change.fT4B = pct_fT4B(1:n_completed);
        res.outputs.percentage_change.fT3B = pct_fT3B(1:n_completed);
        res.outputs.percentage_change.fT4T = pct_fT4T(1:n_completed);
        res.outputs.percentage_change.fT3T = pct_fT3T(1:n_completed);
        res.outputs.percentage_change.TotalT4B = pct_TotalT4B(1:n_completed);
        res.outputs.percentage_change.TotalT3B = pct_TotalT3B(1:n_completed);
        res.outputs.percentage_change.T4RBT = pct_T4RBT(1:n_completed);
        res.outputs.percentage_change.T3RBT = pct_T3RBT(1:n_completed);
        res.outputs.percentage_change.T4LT = pct_T4LT(1:n_completed);
        res.outputs.percentage_change.T3LT = pct_T3LT(1:n_completed);

        % Outputs - phase changes
        res.outputs.phase_change.fT4B = phase_fT4B(1:n_completed);
        res.outputs.phase_change.fT3B = phase_fT3B(1:n_completed);
        res.outputs.phase_change.fT4T = phase_fT4T(1:n_completed);
        res.outputs.phase_change.fT3T = phase_fT3T(1:n_completed);
        res.outputs.phase_change.TotalT4B = phase_TotalT4B(1:n_completed);
        res.outputs.phase_change.TotalT3B = phase_TotalT3B(1:n_completed);
        res.outputs.phase_change.T4RBT = phase_T4RBT(1:n_completed);
        res.outputs.phase_change.T3RBT = phase_T3RBT(1:n_completed);
        res.outputs.phase_change.T4LT = phase_T4LT(1:n_completed);
        res.outputs.phase_change.T3LT = phase_T3LT(1:n_completed);

        % Derived quantities - ratios
        res.derived.fT3_to_fT4_ratio = pct_fT3B(1:n_completed) ./ pct_fT4B(1:n_completed);
        res.derived.T3_to_T4_RB_ratio = pct_T3RBT(1:n_completed) ./ pct_T4RBT(1:n_completed);
        res.derived.T3_to_T4_liver_ratio = pct_T3LT(1:n_completed) ./ pct_T4LT(1:n_completed);
        res.derived.T3_to_T4_total_B_ratio = pct_TotalT3B(1:n_completed) ./ pct_TotalT4B(1:n_completed);

        % Metadata
        res.metadata.timestamp = datetime('now');
        res.metadata.n_samples_completed = n_completed;
        res.metadata.circadian_frequency_rad_s = cfg.bode.circadian_frequency;
        res.metadata.steady_state_level = steady_state_level;
        res.metadata.config = cfg;
        res.metadata.version = '3.0_refactored';
    end

end
