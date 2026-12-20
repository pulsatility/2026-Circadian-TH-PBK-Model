function config = config_compass_plot()
% CONFIG_COMPASS_PLOT Configuration settings for compass plots
%
% Returns a struct with compass plot-specific configuration settings.
% For analysis-wide settings (compartment names, parameter categories, etc.),
% use config_pbk_analysis.m instead.
%
% Output:
%   config - Struct with fields:
%            .colors - Color scheme (struct) [hour_labels, grid, boundary inherited from global]
%            .plot - Plot dimensions and styling (struct)
%            .radial - Radial circles and labels (struct)
%            .labels - Label positioning settings (struct)
%
% Example:
%   cfg = config_compass_plot();
%   arrow_color = cfg.colors.T4_arrow;
%
% See also: create_compass_plot, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Color Scheme (Professional, publication-ready)
config.colors.T4_arrow = [0.00 0.27 0.60];      % Royal Blue
config.colors.T3_arrow = [0.85 0.33 0.10];      % Vermilion (red-orange)
config.colors.hour_labels = global_cfg.visualization.colors.labels;  % Inherited from global (Black)
config.colors.ratio_labels = [0.27 0.51 0.71];  % Steel Blue
config.colors.grid_lines = global_cfg.visualization.colors.grid;     % Inherited from global (Light gray)
config.colors.boundary = global_cfg.visualization.colors.boundary;   % Inherited from global (Medium gray)

%% Plot Dimensions and Styling
config.plot.max_lim = 6;                % Outer boundary at r=6
config.plot.arrow_linewidth = 5;        % Arrow thickness
config.plot.grid_linewidth = 2;         % Grid circle thickness
config.plot.boundary_linewidth = 5;     % Outer boundary thickness
config.plot.axis_fontsize = 36;         % Axis font size (hour labels)

%% Radial Circles and Labels
% Fixed circles at r=[1,2,3,4,5] for evenly spaced decade markers
% T4 reference is at r=3 (ratio=1)
% Formula: actual_ratio = 10^(r-3)
config.radial.custom_radii = [1, 2, 3, 4, 5];
config.radial.ratio_values = [0.01, 0.1, 1, 10, 100];
config.radial.ratio_labels = {'0.01', '0.1', '1', '10', '100'};
config.radial.num_circles = 5;
config.radial.hide_innermost_label = true;  % Don't show 0.01 label (too crowded)

%% Label Positioning
config.labels.font_size = 48;                   % Label font size (ratio labels)
config.labels.default_angle = 225;              % Default R-axis label angle (degrees)
config.labels.radial_offset = 0.0;              % Offset labels radially (+0.4 units)
config.labels.hour_radius_factor = 0.80;        % Hour labels well inside compass
config.labels.hour_radius_factor_180 = 0.75;    % ±12h label slightly more inward
config.labels.hour_radius_factor_210 = 0.78;    % -10h label slightly more inward
config.labels.hour_rotation_offset = 0;         % No rotation offset for hour labels

%% Hour Label Mapping
% Maps degree positions to hour labels (counter-clockwise from 0h at 0°)
% Top half = positive hours, bottom half = negative hours, ±12h at left
config.labels.hour_map = containers.Map(...
    {'0', '30', '60', '90', '120', '150', '180', '210', '240', '270', '300', '330'}, ...
    {'0h', '2h', '4h', '6h', '8h', '10h', char([177 '12h']), '-10h', '-8h', '-6h', '-4h', '-2h'}...  % char(177) = ±
);

end
