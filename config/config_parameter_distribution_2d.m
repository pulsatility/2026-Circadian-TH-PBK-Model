function config = config_parameter_distribution_2d()
% CONFIG_PARAMETER_DISTRIBUTION_2D Configuration for 2D parameter distribution plot (Figure 4f)
%
% Returns a structure with formatting parameters for 2D parameter distribution
% plot showing alpha vs beta (intrathyroidal conversion), colored by PAR ratio.
%
% Syntax:
%   config = config_parameter_distribution_2d()
%
% Outputs:
%   config - Structure with fields:
%       .colors - Color scheme for PAR groups [labels inherited from global]
%       .font - Font settings (sizes, family) [inherited from global]
%       .markers - Marker size and style [size inherited from global]
%
% Color Scheme (matches Figure 4d):
%   Teal/Emerald Green - PAR > 1 (T3 dominates)
%   Royal Purple - PAR <= 1 (T4 dominates)
%
% Example:
%   cfg = config_parameter_distribution_2d();
%   fig = plot_parameter_distribution_2d(results, 'Config', cfg);
%
% See also: plot_parameter_distribution_2d, config_phase_relationship, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Color Scheme (PAR-based grouping - matches Figure 4d)
config.colors.PAR_high = [0.10 0.60 0.45];     % Teal/Emerald Green (PAR > 1)
config.colors.PAR_low = [0.50 0.20 0.60];      % Royal Purple (PAR <= 1)

%% Font Settings (inherited from global config)
config.font.label_size = global_cfg.visualization.font.label_size;
config.font.tick_size = global_cfg.visualization.font.tick_size;
config.font.title_size = global_cfg.visualization.font.title_size;
config.font.family = global_cfg.visualization.font.family;

%% Label Colors (inherited from global config)
config.colors.axis_labels = global_cfg.visualization.colors.labels;
config.colors.tick_labels = global_cfg.visualization.colors.labels;

%% Marker Settings (size inherited from global config)
config.markers.size = global_cfg.visualization.markers.size_default;
config.markers.style = global_cfg.visualization.markers.style_scatter;

%% Plot Settings
config.plot.figure_position = [100 100 800 600];
config.plot.show_grid = true;
config.plot.show_legend = true;
config.plot.legend_location = 'best';

end
