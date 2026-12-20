function fig = plot_3d_scatter_phase_magnitude(results, varargin)
% PLOT_3D_SCATTER_PHASE_MAGNITUDE Create 3D phase-magnitude scatter plot
%
% Generates 3D scatter plots of fT4B phase vs fT3B phase vs fT3:fT4 ratio
% Corresponds to paper Figures 3a (full) and 3b (filtered)
%
% Syntax:
%   fig = plot_3d_scatter_phase_magnitude(results)
%   fig = plot_3d_scatter_phase_magnitude(results, 'FilterBounds', true)
%   fig = plot_3d_scatter_phase_magnitude(..., 'Title', 'My Plot')
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'FilterBounds'  - Apply physiological bounds filtering (default: false)
%   'Bounds'        - Bounds structure (default: config_filtering_bounds())
%   'Title'         - Plot title (default: '')
%   'SaveAs'        - Filename to save (.fig) (default: '', no save)
%   'ShowBoundingBox' - Draw red bounding box overlay (default: false)
%   'MarkerSize'    - Scatter marker size (default: auto)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'UseLogScale'   - Use logarithmic z-axis (default: true)
%   'ZLimits'       - Z-axis limits [min max] (default: auto-detect from data)
%   'XPhaseLimits'  - Fixed fT4B (x) phase limits in DEGREES, applied only when
%                     FilterBounds is true (default: [] = auto-fit to the
%                     filtered data, as the paper's Figure 4b does).
%                     15 deg = 1 h, so [-75 75] is [-5 5] h. The y (fT3B)
%                     axis always auto-fits.
%   'XTickInterval' - Tick spacing in DEGREES for that pinned x axis
%                     (15 = every 1 h). Default [] = adaptive.
%   'Config'        - Config structure (default: config_3d_scatter())
%
% Outputs:
%   fig - Figure handle
%
% VISUALIZATION NOTES:
%
% Hour Axis Transformation (applies to both X and Y axes):
%   - Phase data is shifted to create continuous 0-24h display
%   - Positive degrees (>0°) are shifted by -360° before plotting
%   - Example: +45° → -315° → displays as "21h" (continuous after 18h)
%   - This prevents axis wrapping at 0h/24h boundary
%   - Original data remains unchanged; only display coordinates are shifted
%
% Adaptive Tick Intervals:
%   - Full 24h range (≥300°): 4h intervals (0h, 4h, 8h, ..., 20h)
%   - Small range (<90°, <6h): 1h intervals for precision
%   - Medium range: 2h intervals (default)
%   - Duplicate 0h label removed (at both -360° and 0°)
%
% Color Schemes:
%   - Figure 4a (FilterBounds=false): Dark Charcoal (all points)
%   - Figure 4b (FilterBounds=true): PAR-based coloring
%     * Goldenrod: PAR valid (1/3 ≤ PAR ≤ 3), size 36
%     * Cool Grey: PAR invalid, size 18
%
% To revert to alternative axis displays:
%   1. Degrees: Remove data shifting (lines 120-125), use degree labels
%   2. Hours without shift: Remove -360 shift, causes wrap at 12h
%
% Example:
%   % Full parameter space (Figure 4a)
%   fig1 = plot_3d_scatter_phase_magnitude(results, ...
%       'SaveAs', 'outputs/Figure_4a_full_space.fig');
%
%   % Filtered parameter space (Figure 4b)
%   fig2 = plot_3d_scatter_phase_magnitude(results, ...
%       'FilterBounds', true, ...
%       'ShowBoundingBox', false, ...
%       'SaveAs', 'outputs/Figure_4b_filtered.fig');
%
% See also: run_bode_monte_carlo, config_filtering_bounds

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'FilterBounds', false, @islogical);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'ShowBoundingBox', false, @islogical);
addParameter(p, 'MarkerSize', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'UseLogScale', true, @islogical);  % Log scale for z-axis
addParameter(p, 'ZLimits', [], @(x) isempty(x) || (isnumeric(x) && length(x)==2));  % Auto-detect if empty
% fT4B (x) phase limits in DEGREES, for the filtered (FilterBounds) branch
% only. Empty (default) keeps the historical auto-fit to the filtered data.
% The y (fT3B depth) axis always auto-fits -- pinning it too shrinks the
% filtered cloud into a corner of an otherwise empty box.
addParameter(p, 'XPhaseLimits', [], @(x) isempty(x) || (isnumeric(x) && length(x)==2));
% Tick spacing in DEGREES for that pinned x axis (15 deg = 1 h). Empty uses
% the adaptive interval chosen from the range.
addParameter(p, 'XTickInterval', [], @(x) isempty(x) || isscalar(x));
addParameter(p, 'Config', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ViewAngle', [], @(x) isempty(x) || (isnumeric(x) && length(x)==2));  % [azimuth, elevation]
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render into existing axes (for composite figures)
parse(p, results, varargin{:});

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

% Get config
if isempty(p.Results.Config)
    cfg = config_3d_scatter();
else
    cfg = p.Results.Config;
end

% Extract colors from config for convenience
c_points = cfg.colors.points;
c_box_edge = cfg.colors.box_edge;
c_box_fill = cfg.colors.box_fill;

%% Extract data from results structure
fT4B_phase = results.outputs.phase_change.fT4B;
fT3B_phase = results.outputs.phase_change.fT3B;

% Calculate ratio if not already in derived
if isfield(results, 'derived') && isfield(results.derived, 'fT3_to_fT4_ratio')
    fT3_to_fT4_ratio = results.derived.fT3_to_fT4_ratio;
else
    % Calculate from percentage changes
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    fT3_to_fT4_ratio = fT3B_pct ./ fT4B_pct;
end

%% Apply filtering if requested
if p.Results.FilterBounds
    % Filter based on fT3B phase range ONLY (not ratio)
    % This allows z-axis (ratio) to auto-detect from phase-filtered data
    in_bounds = (fT3B_phase >= bounds.fT3B_phase_min & fT3B_phase <= bounds.fT3B_phase_max);

    fT4B_phase = fT4B_phase(in_bounds);
    fT3B_phase = fT3B_phase(in_bounds);
    fT3_to_fT4_ratio = fT3_to_fT4_ratio(in_bounds);

    fprintf('Filtered: %d/%d points (%.1f%%) within fT3B phase bounds [%.0f°, %.0f°]\n', ...
        sum(in_bounds), length(in_bounds), 100*sum(in_bounds)/length(in_bounds), ...
        bounds.fT3B_phase_min, bounds.fT3B_phase_max);
end

%% Create figure (or render into provided axes for composite figures)
if ~isempty(p.Results.ParentAxes)
    ax = p.Results.ParentAxes;
    fig = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so unqualified scatter3/view/etc. land in it
else
    fig = figure('Position', p.Results.FigurePosition);
end

% Use original phase values directly for symmetric -12h to +12h display
% No shifting needed - data stays in -180° to +180° range
fT4B_phase_display = fT4B_phase;
fT3B_phase_display = fT3B_phase;

%% Plot based on filtering mode
if p.Results.FilterBounds
    % Figure 4b: Use PAR-based color scheme (like Figure 4e)
    % Determine PAR validity among filtered points
    ratio_valid = (fT3_to_fT4_ratio >= bounds.ratio_min & ...
                   fT3_to_fT4_ratio <= bounds.ratio_max);

    valid_idx = ratio_valid;      % Goldenrod (physiological)
    invalid_idx = ~ratio_valid;   % Cool Grey (non-physiological)

    fprintf('  PAR valid: %d (%.1f%% of phase-filtered)\n', ...
        sum(valid_idx), 100*sum(valid_idx)/length(fT3_to_fT4_ratio));
    fprintf('  PAR invalid: %d (%.1f%% of phase-filtered)\n', ...
        sum(invalid_idx), 100*sum(invalid_idx)/length(fT3_to_fT4_ratio));

    % Report ranges for all filtered points (not just PAR-valid)
    fprintf('  fT4B phase range: [%.1f°, %.1f°] ([%.2fh, %.2fh])\n', ...
        min(fT4B_phase), max(fT4B_phase), min(fT4B_phase)/15, max(fT4B_phase)/15);
    fprintf('  PAR range: [%.3f, %.3f]\n', ...
        min(fT3_to_fT4_ratio), max(fT3_to_fT4_ratio));

    % Plot PAR-invalid first (background - smaller, Cool Grey)
    if sum(invalid_idx) > 0
        scatter3(fT4B_phase_display(invalid_idx), fT3B_phase_display(invalid_idx), ...
            fT3_to_fT4_ratio(invalid_idx), cfg.markers.size_invalid, ...
            cfg.colors.invalid, '.');
    end
    hold on;

    % Plot PAR-valid on top (foreground - larger, Goldenrod)
    if sum(valid_idx) > 0
        scatter3(fT4B_phase_display(valid_idx), fT3B_phase_display(valid_idx), ...
            fT3_to_fT4_ratio(valid_idx), cfg.markers.size_valid, ...
            cfg.colors.valid, '.');
    end
else
    % Figure 4a: Use single color (Dark Charcoal)
    if isempty(p.Results.MarkerSize)
        marker_size = cfg.markers.full_size;
    else
        marker_size = p.Results.MarkerSize;
    end
    scatter3(fT4B_phase_display, fT3B_phase_display, fT3_to_fT4_ratio, marker_size, ...
        c_points, '.');  % Dark Charcoal
    hold on;
end

%% Add bounding box if requested
if p.Results.ShowBoundingBox
    % Use original bounds directly - no shifting needed for -180 to +180 range
    draw_bounding_box(bounds, c_box_edge, c_box_fill);
end

%% Formatting
xlabel('{\itfT4} phase (h)', ...
    'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, ...
    'Color', cfg.colors.axis_labels);

ylabel('{\itfT3} phase (h)', ...
    'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, ...
    'Color', cfg.colors.axis_labels);

% Z-axis label depends on scale type
if p.Results.UseLogScale
    zlabel('PAR', ...
        'FontSize', cfg.font.label_size, ...
        'FontName', cfg.font.family, ...
        'Color', cfg.colors.axis_labels);
else
    zlabel('PAR', ...
        'FontSize', cfg.font.label_size, ...
        'FontName', cfg.font.family, ...
        'Color', cfg.colors.axis_labels);
end

if ~isempty(p.Results.Title)
    title(p.Results.Title, ...
        'FontSize', cfg.font.title_size, ...
        'FontName', cfg.font.family);
end

% Set axis properties
ax = gca;
ax.FontSize = cfg.font.tick_size;
ax.FontName = cfg.font.family;
global_cfg = config_pbk_analysis();
ax.LineWidth = global_cfg.visualization.line_width;  % Match other Figure 4 plots (from global config)
ax.XColor = cfg.colors.tick_labels;
ax.YColor = cfg.colors.tick_labels;
ax.ZColor = cfg.colors.tick_labels;
box on;
grid on;

% Set axis limits and ticks
if ~p.Results.FilterBounds
    % Figure 4a (full space): Match Figure 2g styling
    xlim([-195, 195]);  % -13h to +13h (-13*15° to 13*15°)
    ylim([-195, 195]);  % -13h to +13h

    % Set tick positions and labels (3h intervals from -12h to +12h)
    x_tick_degrees = -180:45:180;  % [-180, -135, -90, -45, 0, 45, 90, 135, 180]
    y_tick_degrees = -180:45:180;

    % Convert degrees to hours for labels
    x_tick_hours = x_tick_degrees / 15;
    y_tick_hours = y_tick_degrees / 15;

    % Format as numbers only (no "h" suffix, since it's in axis label)
    x_tick_labels = arrayfun(@(h) sprintf('%g', h), x_tick_hours, 'UniformOutput', false);
    y_tick_labels = arrayfun(@(h) sprintf('%g', h), y_tick_hours, 'UniformOutput', false);

    ax.XTick = x_tick_degrees;
    ax.YTick = y_tick_degrees;
    ax.XTickLabel = x_tick_labels;
    ax.YTickLabel = y_tick_labels;
else
    % Figure 4b (filtered): auto-scale to fit filtered data, UNLESS the caller
    % pinned an explicit range.
    %
    % Auto-fit makes the axis an artifact of whichever dataset was sampled: the
    % same panel spans a different range for every scenario, so panel B cannot
    % be read against panel A or against another figure's panel B. Passing
    % PhaseLimits opts into a fixed window instead (the Figure 3
    % uses panel A's own [-195, 195] deg = [-13, 13] h so the two 3D panels
    % share one scale). Default stays auto-fit: the paper's Figure 4 predates
    % this option and must keep the limits it was published with.
    xlim('auto');
    ylim('auto');

    % Clamp limits to -12h to +12h range (-180° to +180°)
    x_lim = xlim;
    y_lim = ylim;
    xlim([max(x_lim(1), -180), min(x_lim(2), 180)]);
    ylim([max(y_lim(1), -180), min(y_lim(2), 180)]);

    % Caller-pinned x range overrides the auto-fit (y keeps it).
    if ~isempty(p.Results.XPhaseLimits)
        xlim(p.Results.XPhaseLimits);
    end

    % Adaptive tick intervals based on data range
    x_current_lim = xlim;
    y_current_lim = ylim;

    x_range = diff(x_current_lim);
    y_range = diff(y_current_lim);

    % Choose interval: 45° (3h) for full range, 15° (1h) for small range, 30° (2h) otherwise
    if ~isempty(p.Results.XTickInterval)
        x_interval = p.Results.XTickInterval;
    elseif x_range >= 300  % ~20h or more
        x_interval = 45;   % 3h intervals
    elseif x_range < 90  % <6h
        x_interval = 15;   % 1h intervals
    else
        x_interval = 30;   % 2h intervals
    end

    if y_range >= 300
        y_interval = 45;   % 3h intervals
    elseif y_range < 90
        y_interval = 15;
    else
        y_interval = 30;
    end

    % Generate ticks
    x_tick_degrees = floor(x_current_lim(1)/x_interval)*x_interval : x_interval : ceil(x_current_lim(2)/x_interval)*x_interval;
    y_tick_degrees = floor(y_current_lim(1)/y_interval)*y_interval : y_interval : ceil(y_current_lim(2)/y_interval)*y_interval;

    if ~isempty(p.Results.XPhaseLimits)
        % Pinned x: keep only ticks inside the range. The floor/ceil above
        % rounds outward, which would otherwise put ticks past the axis edge.
        x_tick_degrees = x_tick_degrees(x_tick_degrees >= x_current_lim(1) & x_tick_degrees <= x_current_lim(2));
    else
        % Remove ±180° ticks (±12h) to avoid edge clutter
        x_tick_degrees(abs(x_tick_degrees) == 180) = [];
    end
    y_tick_degrees(abs(y_tick_degrees) == 180) = [];

    % Convert degrees to hours
    x_tick_hours = x_tick_degrees / 15;
    y_tick_hours = y_tick_degrees / 15;

    % Format as numbers only (no "h" suffix, since it's in axis label)
    x_tick_labels = arrayfun(@(h) sprintf('%g', h), x_tick_hours, 'UniformOutput', false);
    y_tick_labels = arrayfun(@(h) sprintf('%g', h), y_tick_hours, 'UniformOutput', false);

    ax.XTick = x_tick_degrees;
    ax.YTick = y_tick_degrees;
    ax.XTickLabel = x_tick_labels;
    ax.YTickLabel = y_tick_labels;
end

% Z-axis limits (ratio)
if ~isempty(p.Results.ZLimits)
    % User explicitly specified z-limits
    zlim(p.Results.ZLimits);
else
    % Let MATLAB automatically determine limits from data
    zlim('auto');
end

% Apply log scale if requested
if p.Results.UseLogScale
    set(gca, 'ZScale', 'log');
    ax.ZMinorGrid = 'off';  % Show only major grid lines (10^1, 10^2, etc.)
end

% Set view angle if specified
if ~isempty(p.Results.ViewAngle)
    view(p.Results.ViewAngle);
end

hold off;

%% Save if requested
if ~isempty(p.Results.SaveAs)
    saveas(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end

%% Helper function to draw bounding box
function draw_bounding_box(bounds, edge_color, fill_color)
% DRAW_BOUNDING_BOX Draw semi-transparent bounding box
%
% Draws a 3D box showing physiological filtering bounds
%
% Inputs:
%   bounds     - Bounds structure with phase and ratio limits
%   edge_color - RGB color for box edges (default: goldenrod)
%   fill_color - RGB color for box fill (default: same as edge)

% Default colors if not provided
if nargin < 2
    edge_color = [0.85 0.65 0.10];  % Goldenrod
end
if nargin < 3
    fill_color = edge_color;
end

x_min = bounds.fT4B_phase_min;
x_max = bounds.fT4B_phase_max;
y_min = bounds.fT3B_phase_min;
y_max = bounds.fT3B_phase_max;
z_min = bounds.ratio_min;
z_max = bounds.ratio_max;

alpha_val = 0.15;  % Transparency (0.1-0.2 range)

% Top face
x = [x_min x_max x_max x_min];
y = [y_min y_min y_max y_max];
z = [z_max z_max z_max z_max];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

% Bottom face
z = [z_min z_min z_min z_min];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

% Front face (y_min)
x = [x_min x_max x_max x_min];
y = [y_min y_min y_min y_min];
z = [z_max z_max z_min z_min];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

% Back face (y_max)
y = [y_max y_max y_max y_max];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

% Left face (x_min)
x = [x_min x_min x_min x_min];
y = [y_min y_max y_max y_min];
z = [z_max z_max z_min z_min];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

% Right face (x_max)
x = [x_max x_max x_max x_max];
patch(x, y, z, fill_color, 'FaceAlpha', alpha_val, 'EdgeColor', edge_color, 'LineWidth', 1.5);

end
