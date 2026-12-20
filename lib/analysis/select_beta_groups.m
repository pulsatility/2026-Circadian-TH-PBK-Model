function sel = select_beta_groups(results, bounds, fig4_path)
% SELECT_BETA_GROUPS Valid beta amplitudes split by the Figure 4 T4 phase range
%
% Reproduces the point selection behind Figure 6 panels G, H and I: keep the
% physiologically valid Monte Carlo points, then split them by whether their
% resulting T4 phase falls inside the T4 phase range spanned by Figure 4's own
% valid points. That split is what the Royal Blue / Forest Green coloring in
% those panels encodes -- it is a cross-scenario comparison against the Figure 4
% baseline, NOT a validity flag (every returned point is already valid).
%
% Syntax:
%   sel = select_beta_groups(results, bounds, fig4_path)
%
% Inputs:
%   results   - Monte Carlo results structure (phases already PHASE_MOD-wrapped;
%               see the note below)
%   bounds    - Bounds structure, e.g. from config_filtering_bounds()
%   fig4_path - Absolute path to the Figure 4 .mat file. If it is missing, every
%               point is categorized as outside the range and a warning is
%               raised, matching plot_beta_distributions.
%
% Outputs:
%   sel - Struct with the valid points only:
%       .beta_de_novo         - beta, de novo synthesis
%       .beta_intrathyroidal  - beta, intrathyroidal conversion
%       .beta_extrathyroidal  - beta, extrathyroidal conversion (RB or liver)
%       .fT4B_phase           - T4 phase of each valid point
%       .within_fig4          - logical, T4 phase inside the Figure 4 range
%       .outside_fig4         - logical, complement of within_fig4
%       .valid_idx            - logical mask into the ORIGINAL, unfiltered arrays
%       .n_valid              - number of valid points
%       .fig4_T4_min/.fig4_T4_max - the Figure 4 T4 phase range, in degrees
%
% PHASE_MOD:
%   This function does NOT apply PHASE_MOD to `results` -- PHASE_MOD is not
%   idempotent, so applying it here as well as in the caller would fold phases
%   twice. Callers pass results that the loader or generator already wrapped.
%   The Figure 4 file loaded here is read through load_monte_carlo_results with
%   'ApplyPhaseMod' true, which is that file's only wrap.
%
% Example:
%   bounds = config_filtering_bounds();
%   sel = select_beta_groups(results, bounds, ...
%       fullfile(pwd, 'data', 'paper', 'figure_4_simulation.mat'));
%   fprintf('%d of %d valid points sit inside the Figure 4 T4 range\n', ...
%       sum(sel.within_fig4), sel.n_valid);
%
% See also: plot_beta_distributions, plot_beta_density, config_filtering_bounds,
%           load_figure4_t4_range, load_monte_carlo_results

%% Extract beta amplitudes (new mc_params format or legacy inputs format)
if isfield(results, 'mc_params')
    amps = results.mc_params.amplitudes;
elseif isfield(results, 'inputs')
    amps = results.inputs.amplitudes;
else
    error('select_beta_groups:NoInputs', ...
        'Results structure must contain mc_params or inputs field');
end

beta_de_novo = amps.beta_T4_de_novo_synthesis_fold;
beta_intrathyroidal = amps.beta_T4_to_T3_intrathyroidal_fold;

% Extrathyroidal conversion is stored under the RB or the liver field depending
% on which tier the run targeted.
if isfield(amps, 'beta_T4_to_T3_RB_fold')
    beta_extrathyroidal = amps.beta_T4_to_T3_RB_fold;
elseif isfield(amps, 'beta_T4_to_T3_liver_fold')
    beta_extrathyroidal = amps.beta_T4_to_T3_liver_fold;
else
    error('select_beta_groups:NoExtrathyroidalBeta', ...
        'Results must contain beta_T4_to_T3_RB_fold or beta_T4_to_T3_liver_fold');
end

%% Filter for physiologically valid points (phase AND ratio bounds)
fT3B_phase = results.outputs.phase_change.fT3B;
fT4B_phase = results.outputs.phase_change.fT4B;
PAR = compute_par(results);

phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR >= bounds.ratio_min & PAR <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points: %d/%d (%.1f%%)\n', ...
    sum(valid_idx), numel(valid_idx), 100 * sum(valid_idx) / numel(valid_idx));

if sum(valid_idx) == 0
    error('select_beta_groups:NoValidPoints', ...
        'No points fall within the physiological bounds.');
end

%% Determine the Figure 4 T4 phase range
% load_figure4_t4_range already does exactly this (including the missing-file
% degradation to inf/-inf, which makes every point compare as "outside"), and is
% the same helper the Figure 5 coloring uses -- so the two stay consistent.
[fig4_T4_min, fig4_T4_max] = load_figure4_t4_range(fig4_path, bounds);

%% Categorize the valid points against that range
fT4B_phase_valid = fT4B_phase(valid_idx);
within_fig4 = (fT4B_phase_valid >= fig4_T4_min & fT4B_phase_valid <= fig4_T4_max);

sel.beta_de_novo = beta_de_novo(valid_idx);
sel.beta_intrathyroidal = beta_intrathyroidal(valid_idx);
sel.beta_extrathyroidal = beta_extrathyroidal(valid_idx);
sel.fT4B_phase = fT4B_phase_valid;
sel.within_fig4 = within_fig4;
sel.outside_fig4 = ~within_fig4;
sel.valid_idx = valid_idx;
sel.n_valid = sum(valid_idx);
sel.fig4_T4_min = fig4_T4_min;
sel.fig4_T4_max = fig4_T4_max;

fprintf('Points within Figure 4 T4 range: %d (%.1f%%)\n', ...
    sum(within_fig4), 100 * sum(within_fig4) / sel.n_valid);
fprintf('Points outside Figure 4 T4 range: %d (%.1f%%)\n', ...
    sum(~within_fig4), 100 * sum(~within_fig4) / sel.n_valid);

end


% ========================================================================
function PAR = compute_par(results)
% COMPUTE_PAR fT3:fT4 percentage-amplitude ratio, preferring the cached field.

if isfield(results, 'derived') && isfield(results.derived, 'fT3_to_fT4_ratio')
    PAR = results.derived.fT3_to_fT4_ratio;
else
    PAR = results.outputs.percentage_change.fT3B ./ ...
          results.outputs.percentage_change.fT4B;
end

end
