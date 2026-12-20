function [t_out, y_out, y_ss, ss_level, osc, param, proc] = run_time_domain_simulation_no_offset(results, sample_idx, varargin)
% RUN_TIME_DOMAIN_SIMULATION_NO_OFFSET Run ODE simulation without clock-time phase offset
%
% Identical to run_time_domain_simulation except the 50° clock offset that
% anchors t=0 to midnight (TSH peaks at 02:40 AM) is NOT applied. Used by
% Figure S3 to report raw ODE phase without the circadian reference shift.
%
% Supports the same ParameterMode options as run_time_domain_simulation:
%   'sample' (default), 'T4_de_novo_only', 'excl_T4_de_novo',
%   'T4_de_novo_adversarial', 'excl_T4_de_novo_adversarial'
%
% See also: run_time_domain_simulation

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addRequired(p, 'sample_idx', @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'SimulationHours', 24000, @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'ParameterMode', 'sample', @(x) ismember(x, {'sample', 'T4_de_novo_only', 'excl_T4_de_novo', ...
    'T4_de_novo_adversarial', 'excl_T4_de_novo_adversarial'}));
parse(p, results, sample_idx, varargin{:});

sim_hours = p.Results.SimulationHours;
param_mode = p.Results.ParameterMode;
i = sample_idx;

%% Compute exact steady state
[param, y0] = initialize_pbk_model();
[~, ~, ~, ss_level, ~, y_ss] = setup_state_space_matrices(param, y0);

%% Extract Monte Carlo parameters for this sample
beta_T4_denovo_fold = safe_field(results.inputs.amplitudes, 'beta_T4_de_novo_synthesis_fold', i);
beta_T3_denovo_fold = safe_field(results.inputs.amplitudes, 'beta_T3_de_novo_synthesis_fold', i);
beta_intra_fold     = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_intrathyroidal_fold', i);
beta_RB_fold        = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_RB_fold', i);
beta_liver_fold     = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_liver_fold', i);

alpha_T4_denovo = safe_field(results.inputs.phases, 'alpha_T4_de_novo_synthesis', i);
alpha_T3_denovo = safe_field(results.inputs.phases, 'alpha_T3_de_novo_synthesis', i);
alpha_T4_intra  = safe_field(results.inputs.phases, 'alpha_T4_intrathyroidal', i);
alpha_T3_intra  = safe_field(results.inputs.phases, 'alpha_T3_intrathyroidal', i);
alpha_T4_RB     = safe_field(results.inputs.phases, 'alpha_T4_RB', i);
alpha_T3_RB     = safe_field(results.inputs.phases, 'alpha_T3_RB', i);
alpha_T4_liver  = safe_field(results.inputs.phases, 'alpha_T4_liver', i);
alpha_T3_liver  = safe_field(results.inputs.phases, 'alpha_T3_liver', i);

%% Override amplitudes/phases if ParameterMode is not 'sample'
if strcmp(param_mode, 'T4_de_novo_only')
    beta_T4_denovo_fold = 0.9999;
    beta_T3_denovo_fold = 0;
    beta_intra_fold     = 0;
    beta_RB_fold        = 0;
    beta_liver_fold     = 0;
    alpha_T4_denovo = 0; alpha_T3_denovo = 0; alpha_T4_intra = 0;
    alpha_T3_intra  = 0; alpha_T4_RB = 0; alpha_T3_RB = 0;
    alpha_T4_liver  = 0; alpha_T3_liver = 0;
elseif strcmp(param_mode, 'excl_T4_de_novo')
    beta_T4_denovo_fold = 0;
    beta_T3_denovo_fold = 0.9999;
    beta_intra_fold     = 0.9999;
    beta_RB_fold        = 0.9999;
    beta_liver_fold     = 0.9999;
    alpha_T4_denovo = 0; alpha_T3_denovo = 0; alpha_T4_intra = 0;
    alpha_T3_intra  = 0; alpha_T4_RB = 0; alpha_T3_RB = 0;
    alpha_T4_liver  = 0; alpha_T3_liver = 0;
elseif strcmp(param_mode, 'T4_de_novo_adversarial')
    % All processes at max; T3 conversion antiphase to T4 synthesis (180°)
    % — conversion peaks when T4 synthesis troughs, maximizing T4 oscillation depth
    beta_T4_denovo_fold = 0.9999;
    beta_T3_denovo_fold = 0.9999;
    beta_intra_fold     = 0.9999;
    beta_RB_fold        = 0.9999;
    beta_liver_fold     = 0.9999;
    alpha_T4_denovo = 0;   alpha_T4_intra  = 0;   alpha_T4_RB = 0;   alpha_T4_liver = 0;
    alpha_T3_denovo = 180; alpha_T3_intra  = 180; alpha_T3_RB = 180; alpha_T3_liver = 180;
elseif strcmp(param_mode, 'excl_T4_de_novo_adversarial')
    % All processes at max, all in-phase (0°)
    % — T4 de novo substrate peaks simultaneously with T3 conversion, maximizing T3
    beta_T4_denovo_fold = 0.9999;
    beta_T3_denovo_fold = 0.9999;
    beta_intra_fold     = 0.9999;
    beta_RB_fold        = 0.9999;
    beta_liver_fold     = 0.9999;
    alpha_T4_denovo = 0; alpha_T3_denovo = 0; alpha_T4_intra = 0;
    alpha_T3_intra  = 0; alpha_T4_RB = 0;    alpha_T3_RB = 0;
    alpha_T4_liver  = 0; alpha_T3_liver = 0;
end

%% Compute absolute amplitudes
ref_T4_denovo = param.k20 / param.VTB;
ref_T3_denovo = param.k22 / param.VTB;
ref_intra     = param.k22 / param.VTB;

beta_T4_denovo_abs = beta_T4_denovo_fold * ref_T4_denovo;
beta_T3_denovo_abs = beta_T3_denovo_fold * ref_T3_denovo;
beta_intra_abs     = beta_intra_fold * ref_intra;

%% Apply max_allowed amplitude capping
max_allowed = 0.9999;
raw_amplitudes = [beta_T4_denovo_fold, beta_T3_denovo_fold, beta_intra_fold, ...
                  beta_RB_fold, beta_liver_fold];
max_amp = max(abs(raw_amplitudes));
if max_amp > max_allowed
    scaling_factor = max_allowed / max_amp;
    beta_T4_denovo_fold = beta_T4_denovo_fold * scaling_factor;
    beta_T3_denovo_fold = beta_T3_denovo_fold * scaling_factor;
    beta_intra_fold     = beta_intra_fold * scaling_factor;
    beta_RB_fold        = beta_RB_fold * scaling_factor;
    beta_liver_fold     = beta_liver_fold * scaling_factor;
end

%% Build proc struct
proc.beta_T4_denovo_fold = beta_T4_denovo_fold;
proc.alpha_T4_denovo     = alpha_T4_denovo;
proc.beta_T3_denovo_fold = beta_T3_denovo_fold;
proc.alpha_T3_denovo     = alpha_T3_denovo;
proc.beta_intra_fold     = beta_intra_fold;
proc.alpha_T3_intra      = alpha_T3_intra;
proc.beta_extra_fold     = beta_RB_fold;
proc.alpha_T3_extra      = alpha_T3_RB;

[k20_A, k20_phi] = SINE_SUM(...
    [beta_T4_denovo_fold * param.k20, beta_intra_fold * param.k22], ...
    [alpha_T4_denovo, alpha_T4_intra]);

[k22_A, k22_phi] = SINE_SUM(...
    [beta_T3_denovo_fold * param.k22, beta_intra_fold * param.k22], ...
    [alpha_T3_denovo, alpha_T3_intra]);

%% Build osc struct (no clock-time offset applied)
osc.k20_A   = k20_A;
osc.k20_phi = k20_phi;
osc.k22_A   = k22_A;
osc.k22_phi = k22_phi;
osc.k24_A   = beta_RB_fold;
osc.k24_phi = alpha_T3_RB;
osc.k26_A   = beta_liver_fold;
osc.k26_phi = alpha_T3_liver;

%% Run ODE simulation
sim_seconds = sim_hours * 3600;
t_coarse_end = sim_seconds - 10 * 24 * 3600;
t_coarse = 0 : 100000 : t_coarse_end;
t_fine   = (t_coarse_end + 1) : 25 : sim_seconds;
tspan = [t_coarse, t_fine];

ode_opts = odeset('RelTol', 1e-10, 'AbsTol', 1e-12);

[t_out, y_out] = ode15s(@(t, y) TH_PBK_Nonspatial_ODE_TimeDomain(t, y, [], param, osc), ...
    tspan, y_ss, ode_opts);

%% Crop to last 48 hours for clean periodic steady-state output
crop_seconds = 48 * 3600;
t_crop_start = t_out(end) - crop_seconds;
crop_idx = t_out >= t_crop_start;
t_out = t_out(crop_idx) - t_crop_start;
y_out = y_out(crop_idx, :);

end

function val = safe_field(s, field_name, idx)
% SAFE_FIELD Extract field value with default of 0 for missing fields.
    if isfield(s, field_name)
        val = s.(field_name)(idx);
    else
        val = 0;
    end
end
