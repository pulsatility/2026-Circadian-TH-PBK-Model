function fig_handle = create_compass_plot(T4_phase, T3_phase, T4_mag, T3_mag, options)
% CREATE_COMPASS_PLOT Creates publication-quality compass plot for Bode analysis
%
% Creates a styled compass plot with T4 and T3 arrows, automatic label
% positioning to avoid overlaps, professional color scheme, and high-quality
% PDF export.
%
% Inputs:
%   T4_phase - Phase angle for T4 arrow (degrees, 0-360)
%   T3_phase - Phase angle for T3 arrow (degrees, 0-360)
%   T4_mag   - Magnitude for T4 arrow (log scale, reference r=3 means ratio=1)
%   T3_mag   - Magnitude for T3 arrow (log scale)
%   options  - Struct with optional fields:
%              .title - Plot title (default: '')
%              .save_path - Path to save .fig file (default: don't save)
%              .config - Custom config struct (default: use config_compass_plot())
%
% Output:
%   fig_handle - Handle to created figure
%
% Features:
%   - Professional color scheme (Royal Blue, Vermilion, Dark Charcoal, Steel Blue)
%   - Automatic R-axis label positioning (avoids arrow overlap)
%   - Counter-clockwise hour labels (0h at 0° East)
%   - Fixed radii [1,2,3,4,5] with decade markers [0.01, 0.1, 1, 10, 100]
%   - Custom grid rendering
%   - Automatic .fig save if save_path provided
%
% Example:
%   % Basic usage
%   fig = create_compass_plot(45, 135, 3, 4);
%
%   % With options
%   opts.title = 'fT4B/fT3B k27';
%   opts.save_path = 'output/fT4B_fT3B/k27.fig';
%   fig = create_compass_plot(45, 135, 3.2, 3.8, opts);
%   close(fig);
%
% See also: config_compass_plot, position_radial_labels, save_figure_with_pdf

% Handle optional parameters
if nargin < 5
    options = struct();
end
if ~isfield(options, 'title')
    options.title = '';
end
if ~isfield(options, 'save_path')
    options.save_path = '';
end
if ~isfield(options, 'config')
    options.config = config_compass_plot();
end

% Extract config for convenience
cfg = options.config;

%% Create figure and set up compass base
fig_handle = figure('Visible', 'on');
% Title removed for publication-quality plots (2026-01-05)
% if ~isempty(options.title)
%     sgtitle(options.title);
% end

% Create invisible compass at boundary to set up axes
x_fake = [0 cfg.plot.max_lim 0 -cfg.plot.max_lim];
y_fake = [cfg.plot.max_lim 0 -cfg.plot.max_lim 0];
h_fake = compass(x_fake, y_fake);
set(h_fake, 'Visible', 'off');
hold on;

%% Draw T4 and T3 arrows
[u, v] = pol2cart(2*pi/360*T4_phase, T4_mag);
h_T4 = compass(u, v);
set(h_T4, 'LineWidth', cfg.plot.arrow_linewidth, 'Color', cfg.colors.T4_arrow);

[u, v] = pol2cart(2*pi/360*T3_phase, T3_mag);
h_T3 = compass(u, v);
set(h_T3, 'LineWidth', cfg.plot.arrow_linewidth, 'Color', cfg.colors.T3_arrow);

%% Configure axis and labels
ax = gca;
ax.FontSize = cfg.plot.axis_fontsize;

% Find all text objects created by compass
degree_labels = findall(ax, 'Type', 'text');

% Process each label
for label = degree_labels'
    original_text = label.String;
    trimmed_text = strtrim(original_text);

    % Check if this is an angular label (hour marker)
    if isKey(cfg.labels.hour_map, trimmed_text)
        % Convert to time format
        label.String = cfg.labels.hour_map(trimmed_text);
        label.FontSize = cfg.labels.font_size;
        label.Color = cfg.colors.hour_labels;

        % Move inward and rotate to offset from radial lines
        current_angle = atan2d(label.Position(2), label.Position(1));
        offset_angle = current_angle + cfg.labels.hour_rotation_offset;

        % Use special radius factor for ±12h label (180°) and -10h label (210°)
        if strcmp(trimmed_text, '180')
            radius_factor = cfg.labels.hour_radius_factor_180;
        elseif strcmp(trimmed_text, '210')
            radius_factor = cfg.labels.hour_radius_factor_210;
        else
            radius_factor = cfg.labels.hour_radius_factor;
        end
        radius_inward = norm(label.Position) * radius_factor;
        label.Position = [radius_inward * cosd(offset_angle), radius_inward * sind(offset_angle)];

    % Check if this is a radial label from MATLAB
    elseif startsWith(original_text, ' ') || ~isempty(regexp(original_text, '^\s+\d', 'once'))
        % Hide MATLAB's automatic radial labels (we'll add custom ones)
        label.String = '';
        label.FontSize = cfg.labels.font_size;

    else
        % Unknown label type - just set font size
        label.FontSize = cfg.labels.font_size;
    end
end

%% Add custom R-axis (ratio) labels
% Automatically position to avoid arrow overlap
label_angle = position_radial_labels(T4_phase, T3_phase, cfg.labels.default_angle);
angle_positions = repmat(label_angle, 1, cfg.radial.num_circles);

% Add labels for each circle (skip innermost if configured)
for idx = 1:cfg.radial.num_circles
    % Skip innermost circle label if configured (too crowded)
    if idx == 1 && cfg.radial.hide_innermost_label
        continue;
    end

    % Position label with radial offset (between circles)
    r = cfg.radial.custom_radii(idx) + cfg.labels.radial_offset;
    label_text = cfg.radial.ratio_labels{idx};
    x_pos = r * cosd(angle_positions(idx));
    y_pos = r * sind(angle_positions(idx));

    text(x_pos, y_pos, label_text, ...
        'FontSize', cfg.labels.font_size, ...
        'HorizontalAlignment', 'center', ...
        'Color', cfg.colors.ratio_labels);
end

%% Clean up default grid and add custom circles
% Find all line objects
gridlines = findall(ax, 'Type', 'line');

% Delete MATLAB's automatic circular grid lines (keep radial spokes)
for idx = 1:numel(gridlines)
    line = gridlines(idx);

    % Skip arrow lines
    if line == h_T4 || line == h_T3
        continue;
    end

    % Circular gridlines have many points (>10); radial spokes have only 2
    if length(line.XData) > 10
        delete(line);  % Delete circular gridlines
    else
        % Keep and style radial spokes
        line.Color = cfg.colors.grid_lines;
        line.LineWidth = 1;
    end
end

% Draw custom grid circles at fixed radii
theta = linspace(0, 2*pi, 100);

for idx = 1:cfg.radial.num_circles
    r = cfg.radial.custom_radii(idx);
    x_circle = r * cos(theta);
    y_circle = r * sin(theta);
    plot(x_circle, y_circle, ...
        'Color', cfg.colors.grid_lines, ...
        'LineWidth', cfg.plot.grid_linewidth);
end

% Draw outer boundary circle
x_boundary = cfg.plot.max_lim * cos(theta);
y_boundary = cfg.plot.max_lim * sin(theta);
plot(x_boundary, y_boundary, ...
    'Color', cfg.colors.boundary, ...
    'LineWidth', cfg.plot.boundary_linewidth);

%% Save figure if path provided
if ~isempty(options.save_path)
    save_figure_with_pdf(fig_handle, options.save_path);
end

end
