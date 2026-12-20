function [t_out, y_out, y_ss, ss_level, osc, param, proc] = run_time_domain_simulation(results, sample_idx, varargin)
% RUN_TIME_DOMAIN_SIMULATION Run ODE simulation with circadian perturbations
%
% Computes the exact steady state, extracts Monte Carlo parameters for the
% given sample, builds the oscillation struct, and runs ode15s with
% sinusoidal parameter modulation to produce time-domain output.
%
% Syntax:
%   [t_out, y_out, y_ss, ss_level, osc, param] = run_time_domain_simulation(results, sample_idx)
%   [...] = run_time_domain_simulation(results, sample_idx, 'SimulationHours', 72)
%
% Inputs:
%   results    - Monte Carlo results structure (from run_bode_monte_carlo)
%   sample_idx - Index of the Monte Carlo sample to simulate
%
% Optional Name-Value Pairs:
%   'SimulationHours' - Duration to simulate in hours (default: 24000)
%   'ParameterMode'   - Override MC amplitudes/phases:
%                        'sample' (default)            - use MC sample values
%                        'T4_de_novo_only'             - only T4 de novo at 0.9999, all others zero
%                        'excl_T4_de_novo'             - all except T4 de novo at 0.9999
%                        'T4_de_novo_adversarial'      - all at 0.9999; T3 conversion antiphase
%                                                        (180°) to T4 synthesis — maximizes T4
%                                                        oscillation depth
%                        'excl_T4_de_novo_adversarial' - all at 0.9999, all in-phase (0°) —
%                                                        T4 substrate peaks with T3 conversion,
%                                                        maximizing T3 amplitude
%
% Outputs:
%   t_out    - Time vector in seconds
%   y_out    - State matrix (n_times x 57)
%   y_ss     - Steady-state vector (57x1)
%   ss_level - Baseline concentrations for 10 outputs (10x1)
%   osc      - Oscillation struct (k20_A, k20_phi, k22_A, k22_phi, etc.)
%   param    - Model parameter struct
%   proc     - Individual biological process amplitudes/phases (pre-SINE_SUM)
%
% See also: TH_PBK_Nonspatial_ODE_TimeDomain, setup_state_space_matrices

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addRequired(p, 'sample_idx', @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'SimulationHours', 24000, @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'ParameterMode', 'sample', @(x) ismember(x, {'sample', 'T4_de_novo_only', 'excl_T4_de_novo', 'T4_de_novo_adversarial', 'excl_T4_de_novo_adversarial'}));
parse(p, results, sample_idx, varargin{:});

sim_hours = p.Results.SimulationHours;
param_mode = p.Results.ParameterMode;
i = sample_idx;

%% Compute exact steady state
[param, y0] = initialize_pbk_model();
[~, ~, ~, ss_level, ~, y_ss] = setup_state_space_matrices(param, y0);

%% Extract Monte Carlo parameters for this sample
% Amplitude fold-changes (default to 0 for fields missing in legacy data)
beta_T4_denovo_fold = safe_field(results.inputs.amplitudes, 'beta_T4_de_novo_synthesis_fold', i);
beta_T3_denovo_fold = safe_field(results.inputs.amplitudes, 'beta_T3_de_novo_synthesis_fold', i);
beta_intra_fold     = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_intrathyroidal_fold', i);
beta_RB_fold        = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_RB_fold', i);
beta_liver_fold     = safe_field(results.inputs.amplitudes, 'beta_T4_to_T3_liver_fold', i);

% Phases (degrees) (default to 0 for fields missing in legacy data)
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

%% Compute absolute amplitudes (matching create_B_matrix convention)
% Reference values at steady state
ref_T4_denovo = param.k20 / param.VTB;
ref_T3_denovo = param.k22 / param.VTB;
ref_intra     = param.k22 / param.VTB;

beta_T4_denovo_abs = beta_T4_denovo_fold * ref_T4_denovo;
beta_T3_denovo_abs = beta_T3_denovo_fold * ref_T3_denovo;
beta_intra_abs     = beta_intra_fold * ref_intra;

%% Build oscillation struct with SINE_SUM for thyroidal params
% For k20: combine intrathyroidal (affecting T4 via -180 phase shift) + de novo T4
% Matching _Oscillations_a3 line 51: SINE_SUM([k20_A*k20, a3_A*k22], [k20_phi, a3_phi-180])
% But here amplitudes are already in absolute rate units (divided by VTB in create_B_matrix),
% so we use the same convention: multiply fold by the param value directly.
% _Oscillations_a3 uses: k20_A*param.k20 and a3_A*param.k22
% create_B_matrix uses: beta_T4_denovo_fold * (k20/VTB) and beta_intra_fold * (k22/VTB)
% For the ODE, k20 enters as k20/VTB, so the additive perturbation amplitude should
% be in the same units. We use the create_B_matrix convention (rate/VTB units).
% But the ODE adds k20/VTB directly, so additive amp should scale k20 directly:
% param.k20 = param.k20 + amp * sin(...) where amp is in pmol/s units.
% _Oscillations_a3: k20_A = SINE_SUM([k20_A*param.k20, a3_A*param.k22], ...)
% So amplitudes for SINE_SUM are in pmol/s (param.k20 units).

%% Apply max_allowed amplitude capping (matching legacy _Oscillations_a3 lines 3-9)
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

%% Build proc struct (individual biological processes, pre-SINE_SUM)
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

%% Build osc struct
osc.k20_A   = k20_A;
osc.k20_phi = k20_phi;
osc.k22_A   = k22_A;
osc.k22_phi = k22_phi;
osc.k24_A   = beta_RB_fold;
osc.k24_phi = alpha_T3_RB;
osc.k26_A   = beta_liver_fold;
osc.k26_phi = alpha_T3_liver;

%% Apply clock-time phase offset so t=0 = midnight, TSH peaks at 02:40
% A sinusoidal input with Bode phase alpha=0 deg naturally peaks at t=6h in
% the cropped 48h window (since 24000h mod 24h = 0, and sin peaks at 90 deg/w).
% Adding clock_offset_deg=50 deg to all input phases shifts this peak to 02:40 AM.
%
% Consequence for compute_amp_phase output:
%   TSH (alpha=0 deg in Bode) peaks at t=2.667h = 40 deg in the 0-360 deg convention.
%   To convert compute_amp_phase phase_deg to hours relative to TSH peak:
%     phase_hours = mod(-(phase_deg - 40) / 15 + 12, 24) - 12;
%   Negative = lags TSH, positive = leads TSH. Range: -12 to +12h.
tsh_peak_hour = 2 + 40/60;                        % 2:40 AM
clock_offset_deg = (6 - tsh_peak_hour) * 15;      % 50 degrees
osc.k20_phi = osc.k20_phi + clock_offset_deg;
osc.k22_phi = osc.k22_phi + clock_offset_deg;
osc.k24_phi = osc.k24_phi + clock_offset_deg;
osc.k26_phi = osc.k26_phi + clock_offset_deg;
proc.alpha_T4_denovo = proc.alpha_T4_denovo + clock_offset_deg;
proc.alpha_T3_denovo = proc.alpha_T3_denovo + clock_offset_deg;
proc.alpha_T3_intra  = proc.alpha_T3_intra  + clock_offset_deg;
proc.alpha_T3_extra  = proc.alpha_T3_extra  + clock_offset_deg;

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
% t=0 represents midnight by convention; the phase offset applied to
% oscillation parameters ensures TSH (phase=0°) peaks at 02:40 AM.
crop_seconds = 48 * 3600;
t_crop_start = t_out(end) - crop_seconds;
crop_idx = t_out >= t_crop_start;
t_out = t_out(crop_idx) - t_crop_start;  % Reset time to start at 0
y_out = y_out(crop_idx, :);

end

function val = safe_field(s, field_name, idx)
% SAFE_FIELD Extract field value with default of 0 for missing fields.
% Handles legacy .mat files where some oscillation parameters are absent.
    if isfield(s, field_name)
        val = s.(field_name)(idx);
    else
        val = 0;
    end
end
