function [cache, cache_file] = load_ode_cache(valid_idx, n_samples)
% LOAD_ODE_CACHE Time-domain (ODE) amplitudes and phases saved for a Monte Carlo run
%
% Solving the full ODE for every valid sample takes hours, so Figure S3 and
% the tier-sample selection behind Figures 9, 10, S4 and S5 read the results
% from a cache. Two places are searched, in order:
%
%   data/paper/figure_s3_ode_cache.mat     the deposited cache for the
%                                          figure_6 run (read only)
%   data/current/figure_s3_ode_cache.mat   written by plot_bode_vs_ode_scatter
%                                          for any other run
%
% A cache is used only if it was computed for the same run: the same total
% sample count and, where the file records them, the same valid samples.
% Anything else returns an empty cache, and the caller recomputes.
%
% Syntax:
%   [cache, cache_file] = load_ode_cache(valid_idx, n_samples)
%
% Inputs:
%   valid_idx - indices of the valid samples, in the order the cache holds them
%   n_samples - total number of samples in the run
%
% Outputs:
%   cache      - struct of the cached variables, or [] if no cache matches
%   cache_file - the file it came from, or '' if none
%
% See also: plot_bode_vs_ode_scatter, select_tier_samples, select_figure9_samples

root = repo_root();
candidates = {
    fullfile(root, 'data', 'paper',   'figure_s3_ode_cache.mat')
    fullfile(root, 'data', 'current', 'figure_s3_ode_cache.mat')
};

cache = [];
cache_file = '';
for k = 1:numel(candidates)
    if ~isfile(candidates{k})
        continue
    end
    c = load(candidates{k});
    same_run = isfield(c, 'n_samples') && c.n_samples == n_samples && ...
               isfield(c, 'ode_fT4B') && numel(c.ode_fT4B) == numel(valid_idx);
    if same_run && isfield(c, 'valid_idx')
        same_run = isequal(c.valid_idx(:), valid_idx(:));
    end
    if same_run
        cache = c;
        cache_file = candidates{k};
        return
    end
end
end
