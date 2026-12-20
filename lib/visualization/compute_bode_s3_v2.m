function bd = compute_bode_s3_v2(results, sample_idx, freq_range, thbp_mask, n_freq)
% COMPUTE_BODE_S3_V2 Compute Bode magnitude (% steady state) and phase (deg)
% for one MC sample at one THBP mask. Despite the s3 in the name it is the
% live engine behind compute_bode_s3_v3 and therefore Figure 10; the archived
% sweep utilities in workflows/utilities also call it.
%
% Returns:
%   bd.freq           - 1×n_freq frequency grid (1/day)
%   bd.pct.<field>    - magnitude as % of steady state, per output channel
%   bd.phase.<field>  - phase (deg), per output channel
%
% thbp_mask = [TBG TTR ALB], 1=keep, 0=zero out (default: [1 1 1])
% n_freq    = number of points on the log frequency grid (default: 200).
%             compute_bode_s3_v3 (Figure 10, S4, S5) passes 600 so that -3 dB corner frequencies can
%             be interpolated to two significant figures.

if nargin < 4 || isempty(thbp_mask)
    thbp_mask = [1 1 1];
end
if nargin < 5 || isempty(n_freq)
    n_freq = 200;
end

field_names = {'fT4B','fT3B','fT4T','fT3T','TotalT4B','TotalT3B', ...
               'T4RBT','T3RBT','T4LT','T3LT'};

[param, y0] = initialize_pbk_model();
% State index mapping per initialize_pbk_model's struct2cell field order.
% Verified against y0(9)=TBGB, y0(10)=TTRB, y0(11)=ALBB (the only THBP
% initial conditions that are non-zero by default — the complexes are
% all 0 initially regardless).
%
% Setting param.<protein>tot = 0 alone leaves the initial free-protein
% concentration in y0 at its physiological value (~5e5 pM for TBGB),
% which contradicts the new zero-total conservation constraint. The
% steady-state solver then converges to a mathematically valid root
% with negative concentrations in some compartments. Zeroing the
% matching y0 entries puts the IC into agreement with the param.
%
% Indices below are exhaustive per protein (free protein + T4/T3/X
% complexes in each compartment). All but body-blood entries are
% already 0 in y0; explicit zeroing here is defense-in-depth in case
% initialize_pbk_model's defaults change.
tbg_state_idx = [2, 6, 9,  13, 17, 20,  24, 28, 31,  37, 41,  54, 55, 56, 57];
ttr_state_idx = [3, 7, 10, 14, 18, 21,  25, 29, 32,  38, 42,  47, 49, 51, 53];
alb_state_idx = [4, 8, 11, 15, 19, 22,  26, 30, 33,  39, 43];

if ~thbp_mask(1)
    param.TBGtot = 0;
    y0(tbg_state_idx) = 0;
end
if ~thbp_mask(2)
    param.TTRtot = 0;
    y0(ttr_state_idx) = 0;
end
if ~thbp_mask(3)
    param.ALBtot = 0;
    y0(alb_state_idx) = 0;
end
[A, C, D, ss_level, ~, y_ss] = setup_state_space_matrices(param, y0);

i = sample_idx;
amp = results.inputs.amplitudes;
b_intra  = safe_field(amp, 'beta_T4_to_T3_intrathyroidal_fold', i, 0);
b_T4_dn  = safe_field(amp, 'beta_T4_de_novo_synthesis_fold',    i, 0);
b_T3_dn  = safe_field(amp, 'beta_T3_de_novo_synthesis_fold',    i, 0);
b_RB     = safe_field(amp, 'beta_T4_to_T3_RB_fold',             i, 0);
b_liver  = safe_field(amp, 'beta_T4_to_T3_liver_fold',          i, 0);

max_allowed = 0.9999;
raw = [b_intra, b_T4_dn, b_T3_dn, b_RB, b_liver];
m = max(abs(raw));
if m > max_allowed
    s = max_allowed / m;
    b_intra = b_intra*s; b_T4_dn = b_T4_dn*s; b_T3_dn = b_T3_dn*s;
    b_RB    = b_RB*s;    b_liver = b_liver*s;
end

ph = results.inputs.phases;
a_T3_dn    = safe_field(ph, 'alpha_T3_de_novo_synthesis', i, 0);
a_T4_dn    = safe_field(ph, 'alpha_T4_de_novo_synthesis', i, 0);
a_T3_intra = safe_field(ph, 'alpha_T3_intrathyroidal',    i, 0);
a_T4_intra = safe_field(ph, 'alpha_T4_intrathyroidal',    i, 0);
a_T3_RB    = safe_field(ph, 'alpha_T3_RB',                i, 0);
a_T4_RB    = safe_field(ph, 'alpha_T4_RB',                i, 0);
a_T3_liv   = safe_field(ph, 'alpha_T3_liver',             i, 0);
a_T4_liv   = safe_field(ph, 'alpha_T4_liver',             i, 0);

B = create_B_matrix(y_ss, param, b_intra, b_T4_dn, b_T3_dn, b_RB, b_liver, ...
    a_T3_dn, a_T4_dn, a_T3_intra, a_T4_intra, a_T3_RB, a_T4_RB, a_T3_liv, a_T4_liv);

freq = logspace(freq_range(1), freq_range(2), n_freq);
w = 2 * pi * freq / (3600 * 24);
evalc('sys = ss(A, B, C, D); [mag, phs] = bode(sys, w);');
mag = squeeze(mag);
phs = squeeze(phs);
pct = mag ./ ss_level * 100;

bd = struct('freq', freq, 'pct', struct(), 'phase', struct());
for k = 1:numel(field_names)
    bd.pct.(field_names{k})   = pct(k, :);
    bd.phase.(field_names{k}) = phs(k, :);
end

end

function val = safe_field(s, field_name, idx, default_val)
if isfield(s, field_name)
    val = s.(field_name)(idx);
else
    val = default_val;
end
end
