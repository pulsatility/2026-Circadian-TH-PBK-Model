function [fig4_T4_min, fig4_T4_max] = load_figure4_t4_range(fig4_path, bounds)
% LOAD_FIGURE3_T4_RANGE Load Figure 4 data and extract T4 phase range
%
% Loads Figure 4 Monte Carlo results and determines the min/max T4 phase
% values from physiologically valid points. Used for color-coding Figure 5
% plots to show which points fall within vs. outside the Figure 4 range.
%
% Syntax:
%   [fig4_T4_min, fig4_T4_max] = load_figure4_t4_range(fig4_path, bounds)
%
% Inputs:
%   fig4_path - Path to Figure 4 simulation data file
%   bounds    - Bounds structure from config_filtering_bounds()
%
% Outputs:
%   fig4_T4_min - Minimum T4 phase (degrees) from Figure 4 valid points
%   fig4_T4_max - Maximum T4 phase (degrees) from Figure 4 valid points
%
% Example:
%   bounds = config_filtering_bounds();
%   [t4_min, t4_max] = load_figure4_t4_range('data/paper/figure_4_simulation.mat', bounds);
%
% See also: config_filtering_bounds

%% Construct absolute path if needed
% Anchored to this file's own location, NOT to pwd. This is a function, so pwd
% is wherever the caller happens to be standing -- and the previous version
% walked up one level from any path containing 'workflows', which gave
% workflows/ (not the root) when called from workflows/utilities/. The miss was
% silent: the file lookup below warns and returns inf/-inf rather than
% erroring, so a caller got a degenerate T4 range and drew a plot whose Figure
% 3 colouring was wrong but plausible.
if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    root_dir  = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
end

%% Check if file exists
if ~exist(fig4_path, 'file')
    warning('load_figure4_t4_range:Fig4NotFound', ...
        'Figure 4 data file not found at: %s\nReturning inf/-inf range.', fig4_path);
    fig4_T4_min = inf;
    fig4_T4_max = -inf;
    return;
end

%% Load Figure 4 results
fprintf('Loading Figure 4 data from: %s\n', fig4_path);
fig4_results = load_monte_carlo_results(fig4_path, 'ApplyPhaseMod', true);

%% Extract Figure 4 outputs
fig4_fT3B_phase = fig4_results.outputs.phase_change.fT3B;
fig4_fT4B_phase = fig4_results.outputs.phase_change.fT4B;

% Calculate Figure 4 PAR
if isfield(fig4_results, 'derived') && isfield(fig4_results.derived, 'fT3_to_fT4_ratio')
    fig4_PAR = fig4_results.derived.fT3_to_fT4_ratio;
else
    fig4_fT3B_pct = fig4_results.outputs.percentage_change.fT3B;
    fig4_fT4B_pct = fig4_results.outputs.percentage_change.fT4B;
    fig4_PAR = fig4_fT3B_pct ./ fig4_fT4B_pct;
end

%% Filter Figure 4 for valid points
fig4_phase_valid = (fig4_fT3B_phase >= bounds.fT3B_phase_min & ...
                    fig4_fT3B_phase <= bounds.fT3B_phase_max);
fig4_ratio_valid = (fig4_PAR >= bounds.ratio_min & ...
                    fig4_PAR <= bounds.ratio_max);
fig4_valid_idx = fig4_phase_valid & fig4_ratio_valid;

fprintf('  Figure 4 valid points: %d/%d (%.1f%%)\n', ...
    sum(fig4_valid_idx), length(fig4_valid_idx), ...
    100*sum(fig4_valid_idx)/length(fig4_valid_idx));

%% Get T4 phase range from valid points
if sum(fig4_valid_idx) > 0
    fig4_T4_phases_valid = fig4_fT4B_phase(fig4_valid_idx);
    fig4_T4_min = min(fig4_T4_phases_valid);
    fig4_T4_max = max(fig4_T4_phases_valid);
    fprintf('  Figure 4 T4 phase range: [%.2f°, %.2f°] ([%.2fh, %.2fh])\n', ...
        fig4_T4_min, fig4_T4_max, fig4_T4_min/15, fig4_T4_max/15);
else
    warning('load_figure4_t4_range:NoValidPoints', ...
        'No valid points found in Figure 4 data. Returning inf/-inf range.');
    fig4_T4_min = inf;
    fig4_T4_max = -inf;
end

end
