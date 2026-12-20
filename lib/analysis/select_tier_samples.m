function [mc_intra, mc_balanced, mc_extra] = select_tier_samples(results)
% SELECT_TIER_SAMPLES Select 3 representative MC samples for Figure 9 tiers
%
% Selects one sample per tier (high intrathyroidal, balanced, high
% extrathyroidal) where the selection criterion is fT3B amplitude closest
% to 5.6%. Uses ODE cache if available, falls back to Bode amplitudes.
%
% Tier definitions (intra_ratio = beta_intra / beta_RB):
%   High intrathyroidal: intra_ratio > 2
%   Balanced:            0.5 <= intra_ratio <= 2
%   High extrathyroidal: intra_ratio < 0.5
%
% Syntax:
%   [mc_intra, mc_balanced, mc_extra] = select_tier_samples(results)
%
% Inputs:
%   results - Monte Carlo results structure with PHASE_MOD already applied
%
% Outputs:
%   mc_intra    - MC index of high intrathyroidal sample
%   mc_balanced - MC index of balanced sample
%   mc_extra    - MC index of high extrathyroidal sample
%
% See also: generate_figure_9, select_figure9_samples, overlay_figure9_samples

%% Apply valid filter
bounds     = config_filtering_bounds();
fT3B_phase = results.outputs.phase_change.fT3B;
PAR_bode   = results.derived.fT3_to_fT4_ratio;

valid_mask = (fT3B_phase >= bounds.fT3B_phase_min & fT3B_phase <= bounds.fT3B_phase_max) & ...
             (PAR_bode   >= bounds.ratio_min       & PAR_bode   <= bounds.ratio_max);
valid_idx  = find(valid_mask);
n_valid    = numel(valid_idx);
fprintf('Valid samples: %d / %d\n', n_valid, numel(valid_mask));

%% Compute intrathyroidal ratio for valid samples
beta_intra  = results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold(valid_idx)';
beta_RB     = results.inputs.amplitudes.beta_T4_to_T3_RB_fold(valid_idx)';
intra_ratio = beta_intra ./ beta_RB;

%% Use ODE amplitudes for selection when this run has a cache
% See load_ode_cache for where it looks and how a cache is matched to a run.
[c, cache_source] = load_ode_cache(valid_idx, numel(valid_mask));
use_ode_cache = ~isempty(c);
ode_fT3B_pct  = [];
if use_ode_cache
    ode_fT3B_pct = c.ode_fT3B * 100;
    fprintf('ODE cache loaded: %d samples (%s)\n', numel(ode_fT3B_pct), cache_source);
else
    fprintf('No ODE cache for this run. Selecting on Bode amplitudes.\n');
end

target_fT3B = 5.6;  % percent

if ~use_ode_cache
    ode_fT3B_pct = results.outputs.percentage_change.fT3B(valid_idx)' * 100;
    fprintf('Using Bode fT3B amplitudes for sample selection.\n');
end

%% Define tier pools
pool_intra    = intra_ratio > 2;
pool_balanced = intra_ratio >= 0.5 & intra_ratio <= 2;
pool_extra    = intra_ratio < 0.5;

[mc_intra,    vi_intra]    = select_sample_in_pool(pool_intra,    ode_fT3B_pct, target_fT3B, valid_idx);

% Restrict balanced pool to samples with prescaled magnitude > 1 for fT3B AND T3RBT
pct_fT3B_bal  = results.outputs.percentage_change.fT3B(valid_idx)';
pct_T3RBT_bal = results.outputs.percentage_change.T3RBT(valid_idx)';
pool_balanced_highamp = pool_balanced & (pct_fT3B_bal > 1) & (pct_T3RBT_bal > 1);
if sum(pool_balanced_highamp) == 0
    warning('No balanced samples with prescaled magnitude > 1 for both fT3B and T3RBT. Falling back to full balanced pool.');
    pool_balanced_highamp = pool_balanced;
end
[mc_balanced, vi_balanced] = select_sample_in_pool(pool_balanced_highamp, ode_fT3B_pct, target_fT3B, valid_idx);

[mc_extra,    vi_extra]    = select_sample_in_pool(pool_extra,    ode_fT3B_pct, target_fT3B, valid_idx);

fprintf('\nSelected samples:\n');
fprintf('  High intrathyroidal: MC %d  (intra_ratio=%.2f)\n', mc_intra,    intra_ratio(vi_intra));
fprintf('  Balanced:            MC %d  (intra_ratio=%.2f)\n', mc_balanced, intra_ratio(vi_balanced));
fprintf('  High extrathyroidal: MC %d  (intra_ratio=%.2g)\n', mc_extra,    intra_ratio(vi_extra));

end

%% -------------------------------------------------------------------------
function [mc_idx, valid_local_idx] = select_sample_in_pool(pool_mask, ode_fT3B_pct, target, valid_idx)
% SELECT_SAMPLE_IN_POOL Find sample in pool with ODE fT3B closest to target.
    pool_vi = find(pool_mask);
    if isempty(pool_vi)
        error('Pool is empty — no samples satisfy the tier criterion.');
    end
    [~, local_best] = min(abs(ode_fT3B_pct(pool_vi) - target));
    valid_local_idx = pool_vi(local_best);
    mc_idx          = valid_idx(valid_local_idx);
end
