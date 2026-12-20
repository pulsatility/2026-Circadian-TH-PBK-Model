function config = config_3d_scatter()
% CONFIG_3D_SCATTER Configuration for 3D scatter plots (Figures 3a & 3b)
%
% Returns a structure with formatting parameters for 3D phase-magnitude
% scatter plots showing fT4B phase vs fT3B phase vs PAR ratio.
%
% Syntax:
%   config = config_3d_scatter()
%
% Outputs:
%   config - Structure with fields:
%       .font - Font settings (sizes, family) [inherited from global]
%       .colors - Color scheme for points, boxes, labels [labels from global]
%       .markers - Marker size settings [sizes from global]
%
% RECENT CHANGES:
%   - Added PAR-based color scheme for Figure 4b filtered view
%     * colors.valid (Goldenrod) and colors.invalid (Cool Grey)
%     * markers.size_valid and markers.size_invalid (inherited from global config)
%   - Figure 4a uses colors.points (Dark Charcoal) for all points
%   - Now inherits font/color/marker settings from config_pbk_analysis
%
% Example:
%   cfg = config_3d_scatter();
%   fig = plot_3d_scatter_phase_magnitude(results, 'Config', cfg);
%
% See also: plot_3d_scatter_phase_magnitude, config_polar_projection, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Font Settings (inherited from global config)
config.font.label_size = global_cfg.visualization.font.label_size;
config.font.tick_size = global_cfg.visualization.font.tick_size;
config.font.title_size = global_cfg.visualization.font.title_size;
config.font.family = global_cfg.visualization.font.family;

%% Label Colors (inherited from global config)
config.colors.axis_labels = global_cfg.visualization.colors.labels;
config.colors.tick_labels = global_cfg.visualization.colors.labels;

%% Point & Box Colors
config.colors.points = [0.20 0.20 0.20];       % Dark Charcoal (neutral - for Figure 4a)
config.colors.box_edge = [0.85 0.65 0.10];     % Goldenrod (physiological region)
config.colors.box_fill = [0.85 0.65 0.10];     % Goldenrod fill (use alpha 0.1-0.2)

% PAR-based validity colors (for Figure 4b filtered view)
config.colors.valid = [0.85 0.65 0.10];        % Goldenrod (physiological)
config.colors.invalid = [0.70 0.75 0.80];      % Cool Grey (non-physiological)

%% Marker Settings (sizes inherited from global config)
config.markers.auto_size = true;       % Auto-detect based on data size
config.markers.full_size = global_cfg.visualization.markers.size_default;
config.markers.filtered_size = global_cfg.visualization.markers.size_default;  % Deprecated - use size_valid/invalid

% PAR-based validity marker sizes (for Figure 4b filtered view)
config.markers.size_valid = global_cfg.visualization.markers.size_default;     % Valid parameter points (foreground)
config.markers.size_invalid = global_cfg.visualization.markers.size_small;     % Invalid parameter points (background - half size)

end
