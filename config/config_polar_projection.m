function config = config_polar_projection()
% CONFIG_POLAR_PROJECTION Configuration for polar projection plots (Figure 4c)
%
% Returns a structure with formatting parameters for polar projection plots
% showing T4/T3 phases as angles and PAR as radius.
%
% Syntax:
%   config = config_polar_projection()
%
% Outputs:
%   config - Structure with fields:
%       .colors - Color scheme for 4 categories [grid/boundary inherited from global]
%       .plot - General plot settings (fonts, sizes) [font settings inherited from global]
%       .labels - Axis label settings [hour_color inherited from global]
%       .markers - Marker size and style
%
% Color Scheme (matching Figure 2 compass arrow colors):
%   Royal Blue   - T4 points with physiological PAR (matches Fig 2 T4 arrow)
%   Vermilion    - T3 points with physiological PAR (matches Fig 2 T3 arrow)
%   Faded Denim  - T4 points with non-physiological PAR (ghost version)
%   Soft Apricot - T3 points with non-physiological PAR (ghost version)
%
% RECENT CHANGES:
%   - Added differentiated marker sizes for visibility:
%     * size_physiological = 6 (dark blue & vermilion)
%     * size_T3_nonphysiological = 6 (light orange)
%     * size_T4_nonphysiological = 18 (light blue - 3x larger to show through dark blue)
%   - Now inherits font/color/line settings from config_pbk_analysis
%
% Example:
%   cfg = config_polar_projection();
%   fig = plot_polar_projection(results, 'Config', cfg);
%
% See also: plot_polar_projection, config_compass_plot, config_pbk_analysis

%% Inherit global visualization settings
global_cfg = config_pbk_analysis();

%% Color Scheme (matching Figure 2 compass arrow colors)
config.colors.T4_physiological = [0.00 0.27 0.60];    % Royal Blue (matches Fig 2 T4 arrow)
config.colors.T3_physiological = [0.85 0.33 0.10];    % Vermilion (matches Fig 2 T3 arrow)
config.colors.T4_nonphysiological = [0.55 0.65 0.80]; % Faded Denim (desaturated Royal Blue)
config.colors.T3_nonphysiological = [0.93 0.70 0.60]; % Soft Apricot (desaturated Vermilion)

%% Plot Settings (font settings inherited from global config)
config.plot.figure_position = [100 100 800 600];
config.plot.axis_fontsize = global_cfg.visualization.font.tick_size;
config.plot.axis_fontname = global_cfg.visualization.font.family;
config.plot.axis_linewidth = global_cfg.visualization.line_width;
config.plot.title_fontsize = global_cfg.visualization.font.title_size;

%% Marker Settings (polar-specific)
%  Original standalone tuning was 6 / 6 / 18. At composite size that buried the
%  vermilion T3 arc under the (large) blue markers, so the blues are dialed down
%  relative to the orange/vermilion foreground: vermilion now reads on top.
%  size_physiological drives BOTH the dark-blue (T4 valid) and vermilion (T3
%  valid) foreground arcs, so the dark blue is shrunk via its own size below.
config.markers.style = 'o';
polar_marker_scale = 0.5;                                   % shrink for the small composite panel
config.markers.size_physiological        = 6  * polar_marker_scale;  % Vermilion T3 + (default) dark-blue T4 foreground
config.markers.size_T3_nonphysiological  = 6  * polar_marker_scale;  % Light orange wedge
config.markers.size_T4_physiological     = 3  * polar_marker_scale;  % Dark blue (smaller so vermilion is visible alongside)
config.markers.size_T4_nonphysiological  = 10 * polar_marker_scale;  % Light blue (behind; smaller than original 18 so it doesn't swamp the arcs)
config.markers.size = config.markers.size_physiological;    % Default (deprecated - use specific sizes above)

%% Grid Styling (inherited from global config)
config.colors.grid_lines = global_cfg.visualization.colors.grid;       % Inherited from global (Light gray)
config.colors.boundary = global_cfg.visualization.colors.boundary;     % Inherited from global (Medium gray)
config.plot.grid_linewidth = global_cfg.visualization.line_width;      % Interior circle thickness
config.plot.boundary_linewidth = global_cfg.visualization.line_width * 2;  % Outer boundary (slightly heavier than grid)

%% Radial Axis Configuration
% Auto-detection: dynamically determine range from data
config.radial.auto_detect = true;           % Auto-detect range from data
config.radial.min_decades = 3;              % Minimum range (orders of magnitude)
config.radial.reference_offset = 2;         % Radius offset (PAR=1 → r=2)

%% Label Settings
% Hour labels for theta axis using symmetric -12h to +12h range
% Top half = positive hours, bottom half = negative hours
% Map from degrees (as strings) to hour labels (2h intervals = 30°)
config.labels.hour_map = containers.Map(...
    {'0', '30', '60', '90', '120', '150', '180', '210', '240', '270', '300', '330'}, ...
    {'0h', '-2h', '-4h', '-6h', '-8h', '-10h', char([177 '12h']), '10h', '8h', '6h', '4h', '2h'});  % char(177) = ±

% Theta (hour) label settings - inherit print-size font from global
config.labels.hour_fontsize = global_cfg.visualization.font.tick_size;   % Theta axis labels
config.labels.hour_color = global_cfg.visualization.colors.labels;  % Inherited from global (Black)

% Radial label settings - inherit print-size font from global
config.labels.radial_fontsize = global_cfg.visualization.font.tick_size; % R-axis labels
config.labels.radial_color = [0.27 0.51 0.71]; % Steel Blue
config.labels.radial_angle = 135;              % Position at 9h (135° in clockwise mode)

%% Theta Axis Settings
config.theta.direction = 'counterclockwise';  % Standard mathematical convention
config.theta.zero_location = 'right';         % 0° at 3 o'clock position

end
