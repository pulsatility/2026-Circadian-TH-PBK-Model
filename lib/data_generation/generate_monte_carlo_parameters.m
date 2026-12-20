function mc_params = generate_monte_carlo_parameters(ref_values, cfg, n_samples, varargin)
% GENERATE_MONTE_CARLO_PARAMETERS Generate random parameter sets for Bode analysis
%
% Creates randomized amplitude and phase parameters for circadian oscillations
% in thyroidal and extrathyroidal hormone synthesis and conversion processes.
% Uses log-uniform sampling for amplitudes and uniform sampling for phases.
%
% Syntax:
%   mc_params = generate_monte_carlo_parameters(ref_values, cfg, n_samples)
%   mc_params = generate_monte_carlo_parameters(ref_values, cfg, n_samples, 'scenario', 'figure6')
%   mc_params = generate_monte_carlo_parameters(ref_values, cfg, n_samples, 'seed', 42)
%
% Inputs:
%   ref_values - Reference values struct from setup_state_space_matrices
%   cfg - Configuration struct from config_pbk_analysis
%   n_samples - Number of Monte Carlo samples to generate
%
% Optional Name-Value Pairs:
%   SCENARIO PRESETS:
%   'scenario' - 'extrathyroidal_only' (default), 'figure4', 'figure5', or 'figure6'
%                Sets defaults for all beta and phase parameters
%
%   BETA AMPLITUDE CONTROL (individual overrides):
%   'beta_T3_de_novo_type' - 'zero', 'fixed', 'log_uniform' (default from scenario)
%   'beta_T3_de_novo_value' - Value if type='fixed' (default: 1)
%   'beta_T4_de_novo_log_range' - [log_min log_max] (default: [-3 3])
%   'beta_intrathyroidal_log_range' - [log_min log_max] (default: [-3 3])
%   'beta_extrathyroidal_log_range' - [log_min log_max] (default: [-3 3])
%
%   PHASE CONTROL (independent ranges):
%   'phase_de_novo_range' - [min max] in degrees (default: [-180 180])
%   'phase_intrathyroidal_range' - [min max] in degrees (default: [-180 180])
%   'phase_extrathyroidal_range' - [min max] in degrees (default: [-180 180])
%
%   COUPLING OPTIONS:
%   'same_phase_thyroidal' - T3 and T4 thyroidal same phase (default: true)
%   'same_phase_extrathyroidal' - RB and liver same phase (default: true)
%   'couple_de_novo_intrathyroidal_phase' - De novo and intrathyroidal share phase (default: from scenario)
%
%   OTHER:
%   'seed' - Random seed for reproducibility (default: none)
%
% Outputs:
%   mc_params - Struct with fields:
%       .n_samples - Number of samples
%       .metadata - Generation settings for reproducibility:
%           .scenario - Scenario name ('extrathyroidal_only', 'figure4', etc.)
%           .seed - Random seed used ([] if not specified)
%           .timestamp - When parameters were generated
%           .beta_T3_de_novo_type - 'zero', 'fixed', or 'log_uniform'
%           .beta_T3_de_novo_value - Fixed value if type='fixed'
%           .couple_de_novo_intrathyroidal_phase - true/false
%           .same_phase_thyroidal - true/false
%           .same_phase_extrathyroidal - true/false
%           .phase_de_novo_range - [min max] degrees
%           .phase_intrathyroidal_range - [min max] degrees
%           .phase_extrathyroidal_range - [min max] degrees
%           .beta_extrathyroidal_active - true/false
%       .amplitudes - Struct with fold-change fields:
%           .beta_T3_de_novo_synthesis_fold (1×n)
%           .beta_T4_de_novo_synthesis_fold (1×n)
%           .beta_T4_to_T3_intrathyroidal_fold (1×n)
%           .beta_T4_to_T3_RB_fold (1×n)
%           .beta_T4_to_T3_liver_fold (1×n)
%       .phases - Struct with phase fields (degrees):
%           .alpha_T3_de_novo_synthesis (1×n)
%           .alpha_T4_de_novo_synthesis (1×n)
%           .alpha_T3_intrathyroidal (1×n)
%           .alpha_T4_intrathyroidal (1×n)
%           .alpha_T3_RB (1×n)
%           .alpha_T4_RB (1×n)
%           .alpha_T3_liver (1×n)
%           .alpha_T4_liver (1×n)
%
% Scenario Presets:
%   'extrathyroidal_only' (default):
%     - All thyroidal/intrathyroidal: zero (no oscillation)
%     - Extrathyroidal: log-uniform [10^-3, 10^3]
%     - All phases: uniform [-180, 180]
%
%   'figure4':
%     - T3 de novo: fixed at 1
%     - T4 de novo: log-uniform [10^-3, 10^3]
%     - Intrathyroidal: log-uniform [10^-3, 10^3]
%     - Extrathyroidal: zero (no oscillation)
%     - Phase coupling: alpha_T3_de_novo = alpha_T3_intrathyroidal
%
%   'figure3':
%     - T3 de novo: fixed at 1
%     - T4 de novo: log-uniform [10^-3, 10^3]  (the only swept amplitude)
%     - Intrathyroidal: zero (no oscillation)
%     - Extrathyroidal: zero (no oscillation)
%     - Phase coupling: alpha_T3_de_novo = alpha_T3_intrathyroidal
%     Reduces Figure 4's parameter space to a single beta and a single phase.
%
%   'figure5':
%     - T3 de novo: fixed at 1
%     - T4 de novo: log-uniform [10^-3, 10^3]
%     - Intrathyroidal: log-uniform [10^-3, 10^3]
%     - Extrathyroidal: zero (no oscillation)
%     - Phase coupling: independent phases for de_novo and intrathyroidal
%
%   'figure6':
%     - T3 de novo: fixed at 1
%     - T4 de novo: log-uniform [10^-3, 10^3]
%     - Intrathyroidal: log-uniform [10^-3, 10^3]
%     - Extrathyroidal: log-uniform [10^-3, 10^3]
%     - All phases: independent
%
% Examples:
%   % Default: only extrathyroidal conversion oscillates
%   mc = generate_monte_carlo_parameters(ref_values, cfg, 10000);
%
%   % Figure 6 scenario (comprehensive)
%   mc = generate_monte_carlo_parameters(ref_values, cfg, 10000, 'scenario', 'figure6');
%
%   % Custom: T3 de novo off, T4 de novo on
%   mc = generate_monte_carlo_parameters(ref_values, cfg, 1000, ...
%       'beta_T3_de_novo_type', 'zero', ...
%       'beta_T4_de_novo_log_range', [-3 3]);
%
%   % Reproducible sampling
%   mc = generate_monte_carlo_parameters(ref_values, cfg, 1000, 'seed', 42);
%
%   % Reproduce from saved results
%   load('my_results.mat');  % Contains results from run_bode_monte_carlo
%   old_seed = results.inputs.metadata.seed;
%   old_scenario = results.inputs.metadata.scenario;
%   mc_reproduced = generate_monte_carlo_parameters(ref_values, cfg, 1000, ...
%       'scenario', old_scenario, 'seed', old_seed);
%
% See also: run_bode_monte_carlo, create_B_matrix, PHASE_MOD

%% Parse inputs
p = inputParser;

% Scenario preset
addParameter(p, 'scenario', 'extrathyroidal_only', ...
    @(x) ischar(x) && ismember(x, {'extrathyroidal_only', 'figure4', 'figure3', 'figure5', 'figure6'}));

% Beta amplitude controls
addParameter(p, 'beta_T3_de_novo_type', '', ...
    @(x) isempty(x) || ismember(x, {'zero', 'fixed', 'log_uniform'}));
addParameter(p, 'beta_T3_de_novo_value', 1, @(x) isnumeric(x) && isscalar(x));
addParameter(p, 'beta_T4_de_novo_log_range', [-3 3], @(x) isnumeric(x) && length(x) == 2);
addParameter(p, 'beta_intrathyroidal_log_range', [-3 3], @(x) isnumeric(x) && length(x) == 2);
addParameter(p, 'beta_extrathyroidal_log_range', [-3 3], @(x) isnumeric(x) && length(x) == 2);

% Phase controls
addParameter(p, 'phase_de_novo_range', [-180 180], @(x) isnumeric(x) && length(x) == 2);
addParameter(p, 'phase_intrathyroidal_range', [-180 180], @(x) isnumeric(x) && length(x) == 2);
addParameter(p, 'phase_extrathyroidal_range', [-180 180], @(x) isnumeric(x) && length(x) == 2);

% Coupling options
addParameter(p, 'same_phase_thyroidal', true, @islogical);
addParameter(p, 'same_phase_extrathyroidal', true, @islogical);
addParameter(p, 'couple_de_novo_intrathyroidal_phase', [], @(x) isempty(x) || islogical(x));

% Other
addParameter(p, 'seed', [], @(x) isempty(x) || (isnumeric(x) && isscalar(x)));

parse(p, varargin{:});

%% Apply scenario defaults
scenario = p.Results.scenario;

% Set beta_T3_de_novo_type based on scenario if not explicitly provided
if isempty(p.Results.beta_T3_de_novo_type)
    if strcmp(scenario, 'figure4') || strcmp(scenario, 'figure3') || ...
            strcmp(scenario, 'figure5') || strcmp(scenario, 'figure6')
        beta_T3_de_novo_type = 'fixed';
    else  % extrathyroidal_only
        beta_T3_de_novo_type = 'zero';
    end
else
    beta_T3_de_novo_type = p.Results.beta_T3_de_novo_type;
end

% Set T4 de novo and intrathyroidal based on scenario
if strcmp(scenario, 'figure3')
    % Figure 3: T4 de novo is the ONLY swept amplitude.
    % Intrathyroidal conversion is switched off so the sweep is a single
    % beta against a single (coupled) phase.
    beta_T4_de_novo_active = true;
    beta_intrathyroidal_active = false;
elseif strcmp(scenario, 'figure4') || strcmp(scenario, 'figure5') || strcmp(scenario, 'figure6')
    beta_T4_de_novo_active = true;
    beta_intrathyroidal_active = true;
else  % extrathyroidal_only
    beta_T4_de_novo_active = false;
    beta_intrathyroidal_active = false;
end

% Set extrathyroidal based on scenario
if strcmp(scenario, 'figure4') || strcmp(scenario, 'figure3') || strcmp(scenario, 'figure5')
    beta_extrathyroidal_active = false;
else  % figure6, extrathyroidal_only
    beta_extrathyroidal_active = true;
end

% Set de novo-intrathyroidal phase coupling based on scenario
if isempty(p.Results.couple_de_novo_intrathyroidal_phase)
    if strcmp(scenario, 'figure4') || strcmp(scenario, 'figure3')
        couple_de_novo_intra = true;   % Coupled for figure4 / figure3
    else
        couple_de_novo_intra = false;  % Independent for all others
    end
else
    couple_de_novo_intra = p.Results.couple_de_novo_intrathyroidal_phase;
end

%% Set random seed if provided
if ~isempty(p.Results.seed)
    rng(p.Results.seed);
    fprintf('Random seed set to %d for reproducibility\n', p.Results.seed);
end

%% Extract parameters
beta_T3_de_novo_value = p.Results.beta_T3_de_novo_value;
beta_T4_log_range = p.Results.beta_T4_de_novo_log_range;
beta_intra_log_range = p.Results.beta_intrathyroidal_log_range;
beta_extra_log_range = p.Results.beta_extrathyroidal_log_range;

phase_de_novo_range = p.Results.phase_de_novo_range;
phase_intra_range = p.Results.phase_intrathyroidal_range;
phase_extra_range = p.Results.phase_extrathyroidal_range;

same_phase_thy = p.Results.same_phase_thyroidal;
same_phase_extra = p.Results.same_phase_extrathyroidal;

fprintf('Generating %d Monte Carlo parameter sets...\n', n_samples);
fprintf('Scenario: %s\n', scenario);

%% Initialize Output Struct
mc_params = struct();
mc_params.n_samples = n_samples;

% Add metadata for reproducibility and traceability
mc_params.metadata.scenario = scenario;
mc_params.metadata.seed = p.Results.seed;  % [] if not provided
mc_params.metadata.timestamp = datetime('now');
mc_params.metadata.beta_T3_de_novo_type = beta_T3_de_novo_type;
mc_params.metadata.beta_T3_de_novo_value = beta_T3_de_novo_value;
mc_params.metadata.couple_de_novo_intrathyroidal_phase = couple_de_novo_intra;
mc_params.metadata.same_phase_thyroidal = same_phase_thy;
mc_params.metadata.same_phase_extrathyroidal = same_phase_extra;
mc_params.metadata.phase_de_novo_range = phase_de_novo_range;
mc_params.metadata.phase_intrathyroidal_range = phase_intra_range;
mc_params.metadata.phase_extrathyroidal_range = phase_extra_range;
mc_params.metadata.beta_extrathyroidal_active = beta_extrathyroidal_active;

%% Generate Amplitude Fold Changes

% T3 de novo synthesis
switch beta_T3_de_novo_type
    case 'zero'
        mc_params.amplitudes.beta_T3_de_novo_synthesis_fold = zeros(1, n_samples);
    case 'fixed'
        mc_params.amplitudes.beta_T3_de_novo_synthesis_fold = beta_T3_de_novo_value * ones(1, n_samples);
    case 'log_uniform'
        mc_params.amplitudes.beta_T3_de_novo_synthesis_fold = ...
            10.^(beta_T4_log_range(1) + diff(beta_T4_log_range) * rand(1, n_samples));
end

% T4 de novo synthesis
if beta_T4_de_novo_active
    mc_params.amplitudes.beta_T4_de_novo_synthesis_fold = ...
        10.^(beta_T4_log_range(1) + diff(beta_T4_log_range) * rand(1, n_samples));
else
    mc_params.amplitudes.beta_T4_de_novo_synthesis_fold = zeros(1, n_samples);
end

% Intrathyroidal T4-to-T3 conversion
if beta_intrathyroidal_active
    mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold = ...
        10.^(beta_intra_log_range(1) + diff(beta_intra_log_range) * rand(1, n_samples));
else
    mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold = zeros(1, n_samples);
end

% Extrathyroidal T4-to-T3 conversion in RB
if beta_extrathyroidal_active
    mc_params.amplitudes.beta_T4_to_T3_RB_fold = ...
        10.^(beta_extra_log_range(1) + diff(beta_extra_log_range) * rand(1, n_samples));
else
    mc_params.amplitudes.beta_T4_to_T3_RB_fold = zeros(1, n_samples);
end

% Extrathyroidal T4-to-T3 conversion in liver
if same_phase_extra && beta_extrathyroidal_active
    % Assume RB and liver are regulated similarly
    mc_params.amplitudes.beta_T4_to_T3_liver_fold = ...
        mc_params.amplitudes.beta_T4_to_T3_RB_fold;
elseif beta_extrathyroidal_active
    mc_params.amplitudes.beta_T4_to_T3_liver_fold = ...
        10.^(beta_extra_log_range(1) + diff(beta_extra_log_range) * rand(1, n_samples));
else
    mc_params.amplitudes.beta_T4_to_T3_liver_fold = zeros(1, n_samples);
end

%% Generate Phase Angles (degrees)

% De novo synthesis phases
phase_de_novo_min = phase_de_novo_range(1);
phase_de_novo_span = diff(phase_de_novo_range);
mc_params.phases.alpha_T3_de_novo_synthesis = phase_de_novo_min + phase_de_novo_span * rand(1, n_samples);

if same_phase_thy
    % T4 and T3 thyroidal synthesis share same phase
    mc_params.phases.alpha_T4_de_novo_synthesis = ...
        mc_params.phases.alpha_T3_de_novo_synthesis;
else
    mc_params.phases.alpha_T4_de_novo_synthesis = ...
        phase_de_novo_min + phase_de_novo_span * rand(1, n_samples);
end

% Intrathyroidal T4-to-T3 conversion phases
if couple_de_novo_intra
    % Share same phase as de novo synthesis (Figure 4)
    mc_params.phases.alpha_T3_intrathyroidal = mc_params.phases.alpha_T3_de_novo_synthesis;
else
    % Independent phase (Figure 5, Figure 6, extrathyroidal_only)
    phase_intra_min = phase_intra_range(1);
    phase_intra_span = diff(phase_intra_range);
    mc_params.phases.alpha_T3_intrathyroidal = phase_intra_min + phase_intra_span * rand(1, n_samples);
end

% T4 intrathyroidal phase is 180 degrees opposite of T3
mc_params.phases.alpha_T4_intrathyroidal = PHASE_MOD(mc_params.phases.alpha_T3_intrathyroidal - 180);

% Extrathyroidal conversion phases (RB)
if beta_extrathyroidal_active
    phase_extra_min = phase_extra_range(1);
    phase_extra_span = diff(phase_extra_range);
    mc_params.phases.alpha_T3_RB = phase_extra_min + phase_extra_span * rand(1, n_samples);

    % T4 RB phase is 180 degrees opposite of T3
    mc_params.phases.alpha_T4_RB = PHASE_MOD(mc_params.phases.alpha_T3_RB - 180);
else
    % No oscillation - phases not meaningful but set to 0 for consistency
    mc_params.phases.alpha_T3_RB = zeros(1, n_samples);
    mc_params.phases.alpha_T4_RB = zeros(1, n_samples);
end

% Liver phases
if same_phase_extra && beta_extrathyroidal_active
    % Assume RB and liver are regulated similarly in phase
    mc_params.phases.alpha_T3_liver = mc_params.phases.alpha_T3_RB;
    mc_params.phases.alpha_T4_liver = mc_params.phases.alpha_T4_RB;
elseif beta_extrathyroidal_active
    phase_extra_min = phase_extra_range(1);
    phase_extra_span = diff(phase_extra_range);
    mc_params.phases.alpha_T3_liver = phase_extra_min + phase_extra_span * rand(1, n_samples);
    mc_params.phases.alpha_T4_liver = PHASE_MOD(mc_params.phases.alpha_T3_liver - 180);
else
    % No oscillation - phases not meaningful but set to 0 for consistency
    mc_params.phases.alpha_T3_liver = zeros(1, n_samples);
    mc_params.phases.alpha_T4_liver = zeros(1, n_samples);
end

%% Summary Output
fprintf('Monte Carlo parameters generated.\n');
fprintf('  T3 de novo: %s', beta_T3_de_novo_type);
if strcmp(beta_T3_de_novo_type, 'fixed')
    fprintf(' (value=%.2f)', beta_T3_de_novo_value);
end
fprintf('\n');

fprintf('  T4 de novo amplitude range: [%.3e, %.3e]\n', ...
    min(mc_params.amplitudes.beta_T4_de_novo_synthesis_fold), ...
    max(mc_params.amplitudes.beta_T4_de_novo_synthesis_fold));

fprintf('  Intrathyroidal amplitude range: [%.3e, %.3e]\n', ...
    min(mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold), ...
    max(mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold));

fprintf('  Extrathyroidal amplitude range: [%.3e, %.3e]\n', ...
    min(mc_params.amplitudes.beta_T4_to_T3_RB_fold), ...
    max(mc_params.amplitudes.beta_T4_to_T3_RB_fold));

fprintf('  Phase ranges:\n');
fprintf('    De novo: [%.1f, %.1f] degrees\n', phase_de_novo_range(1), phase_de_novo_range(2));
fprintf('    Intrathyroidal: [%.1f, %.1f] degrees\n', phase_intra_range(1), phase_intra_range(2));
fprintf('    Extrathyroidal: [%.1f, %.1f] degrees\n', phase_extra_range(1), phase_extra_range(2));

end
