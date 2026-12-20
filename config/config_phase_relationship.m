function config = config_phase_relationship()
% CONFIG_PHASE_RELATIONSHIP Configuration for phase relationship plot (Figure 4d)
%
% Returns a structure with formatting parameters for 2D phase relationship
% plots showing fT4B phase vs fT3B phase, colored by PAR ratio.
%
% Syntax:
%   config = config_phase_relationship()
%
% Outputs:
%   config - Structure with fields:
%       .colors - Color scheme for PAR groups [labels inherited from global]
%       .font - Font settings (sizes, family) [inherited from global]
%       .markers - Marker size and style [size inherited from global]
%
% Color Scheme:
%   Teal/Emerald Green - PAR > 1 (1 < PAR ≤ 3)
%   Royal Purple - PAR ≤ 1 (1/3 ≤ PAR ≤ 1)
%
% RECENT CHANGES:
%   - Changed marker.style from 'o' (circle) to '.' (dot) for dense data
%   - Removed markers.filled property (dots don't need fill specification)
%   - Matches Figure 4f marker style for consistency
%   - Now inherits font/color/marker settings from config_pbk_analysis
%
% Example:
%   cfg = config_phase_relationship();
%   fig = plot_phase_relationship(results, 'Config', cfg);
%
% See also: plot_phase_relationship, config_3d_scatter, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Color Scheme (PAR-based grouping)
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
