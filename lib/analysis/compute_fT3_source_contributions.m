function src = compute_fT3_source_contributions(results, bounds)
% COMPUTE_FT3_SOURCE_CONTRIBUTIONS Split each admissible point's fT3 rhythm
% into the part made by each circadian input, and score who makes it.
%
% Each Monte Carlo point's Bode output is y = H(jw) * B, with H(jw) fixed for
% the model and B the complex input vector that create_B_matrix builds as a
% SUM of one term per process. So y = sum_p H * B_p exactly: applying H to
% each process's own B_p gives the 24-h wave that process would make alone,
% and those waves add up to the full output. (Checked against the saved Bode
% output on 2026-09-30: median relative error 1e-5 to 5e-5, Figs 3-6.)
%
% Syntax:
%   src = compute_fT3_source_contributions(results)
%   src = compute_fT3_source_contributions(results, bounds)
%
% Inputs:
%   results - Monte Carlo results (phases already PHASE_MOD-wrapped, as every
%             figure generator leaves them)
%   bounds  - config_filtering_bounds() structure (default: that function)
%
% Output struct (all row vectors over the ADMISSIBLE points only, in the
% order find(src.valid) gives):
%   valid      - 1 x N logical mask of admissible points over ALL samples
%   I, D, E    - complex fT3 waves (fraction of mesor) made by conversion
%                alone (IC + EC), by synthesis alone (T3 DNS + T4 DNS), and
%                by EC alone (RB + liver; zero when EC is off)
%   IC         - complex fT3 wave made by intrathyroidal conversion alone
%   T          - complex fT3 wave with every process on (= I + D)
%   conv_share - fair-split (Shapley) share of the fT3 rhythm made by
%                conversion: 1/2 * (1 + (|I| - |D|) / |T|). Lies in [0, 1]
%                because ||I| - |D|| <= |I + D|; the two shares sum to |T|;
%                equals |I| / (|I| + |D|) when the waves do not cancel.
%                Above 1/2 exactly when |I| > |D|, so which process leads
%                does not depend on the choice of share.
%   biggest    - 1 = DNS, 2 = IC, 3 = EC: the single source whose wave alone
%                is largest (Figure 6's three-way split; the fair split is not
%                used here because with three sources a share can go negative)
%   fT4B_h     - fT4B phase (h), same wrapping as the rest of the figures
%
% See also: create_B_matrix, setup_state_space_matrices, config_filtering_bounds

if nargin < 2 || isempty(bounds)
    bounds = config_filtering_bounds();
end

cfg = config_pbk_analysis();
w   = cfg.bode.circadian_frequency;

% Model frequency response, computed once
[param, y0] = initialize_pbk_model();
[A, C, ~, ss_level, ~, y_ss] = setup_state_space_matrices(param, y0);
H = C / (1i*w*eye(size(A)) - A);
H = H(2, :) ./ ss_level(2);              % fT3B row, as a fraction of its mesor

% Same reference rates as create_B_matrix: they turn beta folds into B entries.
ref_T4DNS = param.k20 / param.VTB;
ref_T3DNS = param.k22 / param.VTB;
ref_IC    = param.k22 / param.VTB;
ref_RB    = param.k24 * y_ss(34) * param.fuT4RBT;
ref_LIV   = param.k26 * y_ss(44) * param.fuT4LT;

% Admissible set, exactly as the panels filter it
ph  = results.outputs.phase_change;
pc  = results.outputs.percentage_change;
PAR = pc.fT3B ./ pc.fT4B;
valid = ph.fT3B >= bounds.fT3B_phase_min & ph.fT3B <= bounds.fT3B_phase_max & ...
        PAR >= bounds.ratio_min & PAR <= bounds.ratio_max;
valid = valid(:).';
n = nnz(valid);

am = results.inputs.amplitudes;  al = results.inputs.phases;
g  = @(s, f) field_or_zero(s, f, valid, n);
e  = @(f) exp(1i * deg2rad(g(al, f)));

% States 12/16 thyroid T4/T3, 34/35 RB, 44/45 liver
T4DNS = H(12) * g(am, 'beta_T4_de_novo_synthesis_fold') * ref_T4DNS .* e('alpha_T4_de_novo_synthesis');
T3DNS = H(16) * g(am, 'beta_T3_de_novo_synthesis_fold') * ref_T3DNS .* e('alpha_T3_de_novo_synthesis');
bIC = g(am, 'beta_T4_to_T3_intrathyroidal_fold') * ref_IC;
IC  = H(12) * bIC .* e('alpha_T4_intrathyroidal') + H(16) * bIC .* e('alpha_T3_intrathyroidal');
bRB = g(am, 'beta_T4_to_T3_RB_fold') * ref_RB;
RB  = H(34) * bRB .* e('alpha_T4_RB') + H(35) * bRB .* e('alpha_T3_RB');
bLV = g(am, 'beta_T4_to_T3_liver_fold') * ref_LIV;
LIV = H(44) * bLV .* e('alpha_T4_liver') + H(45) * bLV .* e('alpha_T3_liver');

src.valid = valid;
src.IC = IC;
src.E  = RB + LIV;
src.I  = IC + src.E;
src.D  = T4DNS + T3DNS;
src.T  = src.I + src.D;
src.conv_share = 0.5 * (1 + (abs(src.I) - abs(src.D)) ./ abs(src.T));
[~, src.biggest] = max([abs(src.D); abs(src.IC); abs(src.E)], [], 1);
fT4 = ph.fT4B(:).';
src.fT4B_h = fT4(valid) / 15;

end

function x = field_or_zero(s, f, valid, n)
% Scenarios that leave a process out omit its field or store a scalar.
if isfield(s, f)
    x = s.(f)(:).';
    if isscalar(x), x = x * ones(1, n); else, x = x(valid); end
else
    x = zeros(1, n);
end
end
