function bounds = config_filtering_bounds()
% CONFIG_FILTERING_BOUNDS Define physiological filtering bounds for Monte Carlo results
%
% Syntax:
%   bounds = config_filtering_bounds()
%
% Outputs:
%   bounds - Structure containing filtering criteria and plot limits
%
% Used by:
%   - filter_valid_parameters.m
%   - plot_3d_scatter_phase_magnitude.m
%   - Visualization workflows
%
% See also: config_pbk_analysis

%% Phase bounds (degrees)
bounds.fT3B_phase_min = -45;
bounds.fT3B_phase_max = 0;
bounds.fT4B_phase_min = -180;
bounds.fT4B_phase_max = 180;

%% Ratio bounds (fT3:fT4)
bounds.ratio_min = 1/3;
bounds.ratio_max = 3;

%% Plot limits
bounds.phase_limits = [-180 180];

% Z-axis limits for logarithmic scale (full parameter space)
% Empty = auto-detect from data
% To set manually, uncomment and edit the line below:
% bounds.ratio_limits_log = [1e-3, 1e3];  % Example: 10^-3 to 10^3
bounds.ratio_limits_log = [];  % Auto-detect

%% Amplitude bounds (percentage change, 0-1 scale)
bounds.fT4B_amp_min = 0;
bounds.fT4B_amp_max = 0.5;  % 50% oscillation
bounds.fT3B_amp_min = 0;
bounds.fT3B_amp_max = 0.5;  % 50% oscillation

end
