function config = config_beta_density()
% CONFIG_BETA_DENSITY Configuration for the beta 2D density panels (Figure 6 G/H/I)
%
% Returns a structure with binning and formatting parameters for the 2D
% histogram (density) counterpart of Figure 6 panels G, H and I. Those panels
% are log-log scatters of the three pairwise beta amplitudes, split into points
% whose T4 phase falls within the Figure 4 T4 phase range (Royal Blue) and
% points outside it (Forest Green). At a million samples the two clouds
% overplot, so the density view bins them instead of drawing every marker.
%
% Syntax:
%   config = config_beta_density()
%
% Outputs:
%   config - Structure with fields:
%       .bins    - 2D histogram binning (edges are built in log10 space)
%       .colors  - Group colors, matching plot_beta_distributions
%       .font    - Font settings [inherited from global]
%       .plot    - Figure position and display options
%
% Binning:
%   Counts are accumulated over log10(beta) because the panels are log-log and
%   the betas span ~6 decades. n_bins applies to BOTH axes, so a bin is square
%   in log space and the two groups share one grid (see 'shared_edges' below).
%
% Example:
%   cfg = config_beta_density();
%   fig = plot_beta_density(results, 'Config', cfg);
%
% See also: plot_beta_density, plot_beta_distributions, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Binning (in log10 space -- panels are log-log)
config.bins.n_bins = 60;          % Bins per axis (both axes, square in log space)

% Build the bin edges from the pooled blue+green data rather than per group, so
% the two density maps are directly comparable cell-for-cell. Turning this off
% lets each group auto-scale to its own extent, which reads better alone but
% makes the blue/green pair non-comparable.
config.bins.shared_edges = true;

% Pad the data range by this fraction of a decade on each side so the outermost
% points are not clipped by the edge of the outermost bin.
config.bins.edge_pad_decades = 0.05;

%% Color scheme (matches plot_beta_distributions Figure 6 G/H/I)
config.colors.within_fig4 = [0.00 0.27 0.60];   % Royal Blue (within Fig 4 T4 range)
config.colors.outside_fig4 = [0.13 0.55 0.13];  % Forest Green (outside Fig 4 T4 range)

% Density colormaps ramp white -> the group color, so an empty bin is blank and
% the densest bin is the same hue the scatter panels use for that group.
config.colors.n_colormap_levels = 256;

%% Color scaling
% 'log'    - color by log10(count); the wedge is orders of magnitude denser
%            than its tails, so linear scaling renders everything but the core
%            as a single flat color. This is the default for that reason.
% 'linear' - color by raw count.
config.colors.scale = 'log';

% Render zero-count bins as the figure background instead of the bottom of the
% colormap, so the occupied region reads as a shape rather than a filled box.
config.colors.blank_empty_bins = true;

%% Font settings (inherited from global config)
config.font.label_size = global_cfg.visualization.font.label_size;
config.font.tick_size = global_cfg.visualization.font.tick_size;
config.font.title_size = global_cfg.visualization.font.title_size;
config.font.family = global_cfg.visualization.font.family;

%% Label colors (inherited from global config)
config.colors.axis_labels = global_cfg.visualization.colors.labels;

%% Line settings (inherited from global config)
config.plot.line_width = global_cfg.visualization.line_width;

%% Plot settings
config.plot.figure_position = [100 100 800 600];
config.plot.show_colorbar = true;
config.plot.show_grid = true;

% Axis tick set. Figure 6 G/H/I force both axes to the same 3-tick decade set so
% every panel reads symmetrically; the density panels inherit that convention.
config.plot.tick_decades = [-2 0 2];   % => 10^-2, 10^0, 10^2

end
