function results = convert_legacy_results(data)
% CONVERT_LEGACY_RESULTS Convert legacy .mat format to structured format
%
% Converts individual variable arrays from legacy Monte Carlo runs into
% the structured results format.
%
% Syntax:
%   results = convert_legacy_results(data)
%
% Inputs:
%   data - Structure from load() containing legacy variables
%
% Outputs:
%   results - Structured results matching run_bode_monte_carlo output
%
% Legacy Format (individual arrays):
%   - percentage_change_fT4B, fT3B, fT4T, fT3T, TotalT4B, TotalT3B, T4RBT, T3RBT, T4LT, T3LT
%   - phase_change_fT4B, fT3B, fT4T, fT3T, TotalT4B, TotalT3B, T4RBT, T3RBT, T4LT, T3LT
%   - beta_T4_to_T3_intrathyroidal_conversion_fold
%   - beta_T4_de_novo_synthesis_fold
%   - beta_T3_de_novo_synthesis_fold
%   - beta_T4_to_T3_RB_conversion_fold
%   - beta_T4_to_T3_liver_conversion_fold
%   - alpha_T3_de_novo_synthesis
%   - alpha_T4_de_novo_synthesis
%   - alpha_T3_due_to_intrathyroidal_conversion
%   - alpha_T4_due_to_intrathyroidal_conversion
%   - alpha_T3_due_to_RB_conversion
%   - alpha_T4_due_to_RB_conversion
%   - alpha_T3_due_to_liver_conversion
%   - alpha_T4_due_to_liver_conversion
%
% New Structured Format:
%   results.inputs.amplitudes.*
%   results.inputs.phases.*
%   results.outputs.percentage_change.*
%   results.outputs.phase_change.*
%   results.derived.fT3_to_fT4_ratio
%
% See also: load_monte_carlo_results

%% Initialize results structure
results = struct();
results.inputs = struct();
results.inputs.amplitudes = struct();
results.inputs.phases = struct();
results.outputs = struct();
results.outputs.percentage_change = struct();
results.outputs.phase_change = struct();
results.derived = struct();
results.metadata = struct();

%% Convert inputs - Amplitudes (beta values)
% Check which amplitude variables exist
if isfield(data, 'beta_T3_de_novo_synthesis_fold')
    results.inputs.amplitudes.beta_T3_de_novo_synthesis_fold = data.beta_T3_de_novo_synthesis_fold;
end

if isfield(data, 'beta_T4_de_novo_synthesis_fold')
    results.inputs.amplitudes.beta_T4_de_novo_synthesis_fold = data.beta_T4_de_novo_synthesis_fold;
end

if isfield(data, 'beta_T4_to_T3_intrathyroidal_conversion_fold')
    results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold = data.beta_T4_to_T3_intrathyroidal_conversion_fold;
end

if isfield(data, 'beta_T4_to_T3_RB_conversion_fold')
    results.inputs.amplitudes.beta_T4_to_T3_RB_fold = data.beta_T4_to_T3_RB_conversion_fold;
end

if isfield(data, 'beta_T4_to_T3_liver_conversion_fold')
    results.inputs.amplitudes.beta_T4_to_T3_liver_fold = data.beta_T4_to_T3_liver_conversion_fold;
end

%% Convert inputs - Phases (alpha values)
if isfield(data, 'alpha_T3_de_novo_synthesis')
    results.inputs.phases.alpha_T3_de_novo_synthesis = data.alpha_T3_de_novo_synthesis;
end

if isfield(data, 'alpha_T4_de_novo_synthesis')
    results.inputs.phases.alpha_T4_de_novo_synthesis = data.alpha_T4_de_novo_synthesis;
end

if isfield(data, 'alpha_T3_due_to_intrathyroidal_conversion')
    results.inputs.phases.alpha_T3_intrathyroidal = data.alpha_T3_due_to_intrathyroidal_conversion;
end

if isfield(data, 'alpha_T4_due_to_intrathyroidal_conversion')
    results.inputs.phases.alpha_T4_intrathyroidal = data.alpha_T4_due_to_intrathyroidal_conversion;
end

if isfield(data, 'alpha_T3_due_to_RB_conversion')
    results.inputs.phases.alpha_T3_RB = data.alpha_T3_due_to_RB_conversion;
end

if isfield(data, 'alpha_T4_due_to_RB_conversion')
    results.inputs.phases.alpha_T4_RB = data.alpha_T4_due_to_RB_conversion;
end

if isfield(data, 'alpha_T3_due_to_liver_conversion')
    results.inputs.phases.alpha_T3_liver = data.alpha_T3_due_to_liver_conversion;
end

if isfield(data, 'alpha_T4_due_to_liver_conversion')
    results.inputs.phases.alpha_T4_liver = data.alpha_T4_due_to_liver_conversion;
elseif isfield(results.inputs.phases, 'alpha_T3_liver')
    % Some legacy runs (data/paper/figure_6_simulation.mat) never saved the
    % liver T4 phase. Downstream code would otherwise default it to 0, which
    % makes liver conversion ADD T4 in phase with the T3 it makes. Rebuild it
    % with generate_monte_carlo_parameters' own rule, and record that we did:
    %   shared RB/liver phase -> copy alpha_T4_RB
    %   independent phase     -> PHASE_MOD(alpha_T3_liver - 180)
    % Checked against the saved Fig 6 Bode output: rebuilding each sample as
    % H(jw)*B matches it (median rel. err 5e-5) with this value, and misses
    % 71% of samples by >1e-3 with 0.
    ph = results.inputs.phases;
    if isfield(ph, 'alpha_T3_RB') && isfield(ph, 'alpha_T4_RB') && ...
            isequal(ph.alpha_T3_liver, ph.alpha_T3_RB)
        results.inputs.phases.alpha_T4_liver = ph.alpha_T4_RB;
        rule = 'copied from alpha_T4_RB (RB and liver share one sampled phase)';
    else
        results.inputs.phases.alpha_T4_liver = PHASE_MOD(ph.alpha_T3_liver - 180);
        rule = 'PHASE_MOD(alpha_T3_liver - 180)';
    end
    results.metadata.inferred_fields.alpha_T4_liver = ...
        ['Not stored in the legacy file; ' rule '.'];
    warning('convert_legacy_results:inferredAlphaT4Liver', ...
        'alpha_T4_liver missing from legacy file; %s.', rule);
end

%% Convert outputs - Percentage changes
output_names = {'fT4B', 'fT3B', 'fT4T', 'fT3T', 'TotalT4B', 'TotalT3B', 'T4RBT', 'T3RBT', 'T4LT', 'T3LT'};

for i = 1:length(output_names)
    name = output_names{i};
    legacy_name = ['percentage_change_' name];

    if isfield(data, legacy_name)
        results.outputs.percentage_change.(name) = data.(legacy_name);
    end
end

%% Convert outputs - Phase changes
for i = 1:length(output_names)
    name = output_names{i};
    legacy_name = ['phase_change_' name];

    if isfield(data, legacy_name)
        results.outputs.phase_change.(name) = data.(legacy_name);
    end
end

%% Calculate derived values
% fT3:fT4 ratio (primary metric for paper figures)
if isfield(results.outputs.percentage_change, 'fT3B') && ...
   isfield(results.outputs.percentage_change, 'fT4B')
    results.derived.fT3_to_fT4_ratio = ...
        results.outputs.percentage_change.fT3B ./ results.outputs.percentage_change.fT4B;
end

% T3RBT:T4RBT ratio (RB tissue)
if isfield(results.outputs.percentage_change, 'T3RBT') && ...
   isfield(results.outputs.percentage_change, 'T4RBT')
    results.derived.T3_to_T4_RB_ratio = ...
        results.outputs.percentage_change.T3RBT ./ results.outputs.percentage_change.T4RBT;
end

% T3LT:T4LT ratio (liver tissue)
if isfield(results.outputs.percentage_change, 'T3LT') && ...
   isfield(results.outputs.percentage_change, 'T4LT')
    results.derived.T3_to_T4_liver_ratio = ...
        results.outputs.percentage_change.T3LT ./ results.outputs.percentage_change.T4LT;
end

%% Add metadata
results.metadata.source = 'converted_from_legacy';
results.metadata.conversion_timestamp = datetime('now');

% Try to infer number of samples
if isfield(results.outputs.phase_change, 'fT4B')
    n_samples = length(results.outputs.phase_change.fT4B);
    results.metadata.n_samples = n_samples;
end

%% Validate conversion
validate_results_structure(results);

end

%% Helper function to validate results structure
function validate_results_structure(results)
% VALIDATE_RESULTS_STRUCTURE Check that results has expected fields
%
% Ensures minimum required fields are present

% Check top-level fields
required_fields = {'inputs', 'outputs', 'derived', 'metadata'};
for i = 1:length(required_fields)
    if ~isfield(results, required_fields{i})
        error('Missing required field: results.%s', required_fields{i});
    end
end

% Check inputs
if ~isfield(results.inputs, 'amplitudes') || ~isfield(results.inputs, 'phases')
    error('Missing required fields: results.inputs.amplitudes or results.inputs.phases');
end

% Check outputs
if ~isfield(results.outputs, 'percentage_change') || ~isfield(results.outputs, 'phase_change')
    error('Missing required fields: results.outputs.percentage_change or results.outputs.phase_change');
end

% Check minimum required outputs (fT4B and fT3B must exist)
if ~isfield(results.outputs.phase_change, 'fT4B') || ~isfield(results.outputs.phase_change, 'fT3B')
    error('Missing required outputs: fT4B and fT3B');
end

% Verify array sizes match
n_fT4B = length(results.outputs.phase_change.fT4B);
n_fT3B = length(results.outputs.phase_change.fT3B);

if n_fT4B ~= n_fT3B
    error('Array size mismatch: fT4B has %d samples, fT3B has %d samples', n_fT4B, n_fT3B);
end

fprintf('Validation passed: %d samples\n', n_fT4B);

end
