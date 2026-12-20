function fig = plot_polar_projection(results, varargin)
% PLOT_POLAR_PROJECTION Create polar coordinate projection of phase-magnitude data
%
% Generates polar plot (Figure 4c) showing T4 and T3 phases as angles and
% the phase amplitude ratio (PAR) as radius for T3 points. Points are
% categorized as physiological or non-physiological based on PAR bounds.
%
% Syntax:
%   fig = plot_polar_projection(results)
%   fig = plot_polar_projection(results, 'PhaseMin', -45)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'FilterBounds'  - Apply fT3B phase filtering (default: true)
%   'Bounds'        - Bounds structure (default: config_filtering_bounds())
%   'PhaseMin'      - Min fT3B phase in degrees (default: from bounds)
%   'PhaseMax'      - Max fT3B phase in degrees (default: from bounds)
%   'RatioMin'      - Min physiological PAR (default: from bounds)
%   'RatioMax'      - Max physiological PAR (default: from bounds)
%   'Title'         - Plot title (default: '')
%   'SaveAs'        - Filename to save (.fig) (default: '', no save)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'Config'        - Config structure (default: config_polar_projection())
%   'UseHourLabels' - Use hour labels instead of degrees (default: true)
%   'Fig4ColorCoding' - Use Figure 4 T4 range for coloring (default: false)
%   'Fig4DataPath'  - Path to Figure 4 data (default: 'data/paper/figure_4_simulation.mat')
%   'ShowNonPhysiological' - Plot the light points whose PAR is outside the
%                   bounds (default: true). Honoured with Fig4ColorCoding; the
%                   figures after Figure 4 pass false so their legends need not
%                   explain the light shades again.
%
% Outputs:
%   fig - Figure handle
%
% Color Scheme:
%   Default (Fig4ColorCoding=false):
%     Gold   - T4 points with physiological PAR
%     Green  - T3 points with physiological PAR
%     Purple - T4 points with non-physiological PAR
%     Blue   - T3 points with non-physiological PAR
%   Figure 4 Coding (Fig4ColorCoding=true):
%     Royal Blue  - T4 within Figure 4 T4 range
%     Forest Green - T4 outside Figure 4 T4 range
%     (T3 coloring unchanged)
%
% Coordinate System:
%   Angle (theta) - Phase in radians (converted from degrees)
%   Radius (r)    - reference_offset + log10(PAR) for T3, reference_offset for T4
%
% IMPORTANT - Visualization Transformation:
%   This function applies display transformations to the input phase data:
%   1. Phase values are NEGATED: theta = -phase * (2*pi/360)
%   2. Direction is set to CLOCKWISE: ax.ThetaDir = 'clockwise'
%   3. Together these show hours increasing clockwise (lag interpretation)
%
%   The INPUT DATA (results.outputs.phase_change) is NOT MODIFIED.
%   These transformations apply ONLY to the theta values used for plotting.
%   Do NOT use the plotted theta positions for downstream analysis - always
%   use the original phase data from results.outputs.phase_change instead.
%
% Example:
%   fig = plot_polar_projection(results, ...
%       'PhaseMin', -45, ...
%       'PhaseMax', 0, ...
%       'SaveAs', 'outputs/Figure_4c.fig');
%
% See also: plot_3d_scatter_phase_magnitude, config_filtering_bounds

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'FilterBounds', true, @islogical);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'PhaseMin', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'PhaseMax', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'RatioMin', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'RatioMax', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'Config', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'UseHourLabels', true, @islogical);
addParameter(p, 'Fig4ColorCoding', false, @islogical);
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'polaraxes'));  % Render into existing polaraxes (for composite figures)
addParameter(p, 'ShowNonPhysiological', true, @islogical);  % false: omit the light (PAR outside bounds) points; Fig4ColorCoding only
parse(p, results, varargin{:});
show_np = p.Results.ShowNonPhysiological;

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

% Get config
if isempty(p.Results.Config)
    cfg = config_polar_projection();
else
    cfg = p.Results.Config;
end

% Override bounds if specified
phase_min = ifelse(~isempty(p.Results.PhaseMin), p.Results.PhaseMin, bounds.fT3B_phase_min);
phase_max = ifelse(~isempty(p.Results.PhaseMax), p.Results.PhaseMax, bounds.fT3B_phase_max);
ratio_min = ifelse(~isempty(p.Results.RatioMin), p.Results.RatioMin, bounds.ratio_min);
ratio_max = ifelse(~isempty(p.Results.RatioMax), p.Results.RatioMax, bounds.ratio_max);

%% Extract data from results structure
fT4B_phase = results.outputs.phase_change.fT4B;
fT3B_phase = results.outputs.phase_change.fT3B;

% Calculate PAR (Phase Amplitude Ratio)
if isfield(results, 'derived') && isfield(results.derived, 'fT3_to_fT4_ratio')
    PAR = results.derived.fT3_to_fT4_ratio;
else
    % Calculate from percentage changes
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    PAR = fT3B_pct ./ fT4B_pct;
end

%% Apply phase filtering if requested
if p.Results.FilterBounds
    % Filter based on fT3B phase range ONLY
    phase_filter = (fT3B_phase >= phase_min & fT3B_phase <= phase_max);

    fT4B_phase = fT4B_phase(phase_filter);
    fT3B_phase = fT3B_phase(phase_filter);
    PAR = PAR(phase_filter);

    fprintf('Phase filtered: %d points within fT3B ∈ [%.0f°, %.0f°]\n', ...
        sum(phase_filter), phase_min, phase_max);
end

%% Auto-detect radial axis range from data
if cfg.radial.auto_detect
    % Find range of PAR values
    PAR_min = min(PAR);
    PAR_max = max(PAR);

    % Round to next/previous power of 10
    % e.g., 0.05 → floor(-1.3) = -2 → 0.01
    % e.g., 500 → ceil(2.7) = 3 → 1000
    log_min = floor(log10(PAR_min));
    log_max = ceil(log10(PAR_max));

    % Ensure minimum range (at least 3 orders of magnitude for visibility)
    if (log_max - log_min) < cfg.radial.min_decades
        log_center = round((log_min + log_max) / 2);
        log_min = log_center - floor(cfg.radial.min_decades / 2);
        log_max = log_center + ceil(cfg.radial.min_decades / 2);
    end

    % Generate radii and labels for each order of magnitude
    radii = [];
    ratio_labels = {};
    for log_val = log_min:log_max
        radii = [radii, log_val + cfg.radial.reference_offset];
        ratio_val = 10^log_val;

        % Format label nicely
        if ratio_val >= 1
            ratio_labels{end+1} = num2str(ratio_val);
        else
            ratio_labels{end+1} = sprintf('%.2g', ratio_val);
        end
    end

    fprintf('Auto-detected PAR range: [%.2e, %.2e] → [10^%d, 10^%d]\n', ...
        PAR_min, PAR_max, log_min, log_max);
    fprintf('Radii: %s\n', mat2str(radii));
    fprintf('Ratio labels: %s\n', strjoin(ratio_labels, ', '));
end

%% Categorize points based on physiological PAR bounds
% Physiological: PAR within [ratio_min, ratio_max]
% Non-physiological: PAR outside bounds
valid_idx = (PAR >= ratio_min & PAR <= ratio_max);
invalid_idx = ~valid_idx;

fprintf('PAR classification: %d physiological, %d non-physiological\n', ...
    sum(valid_idx), sum(invalid_idx));

%% Load Figure 4 T4 range if Fig4ColorCoding enabled
if p.Results.Fig4ColorCoding
    [fig4_T4_min, fig4_T4_max] = load_figure4_t4_range(p.Results.Fig4DataPath, bounds);

    % Categorize T4 points by Figure 4 range
    T4_within_fig4 = (fT4B_phase >= fig4_T4_min & fT4B_phase <= fig4_T4_max);
    T4_outside_fig4 = ~T4_within_fig4;
else
    % Default: all categorization by valid_idx only
    T4_within_fig4 = [];
    T4_outside_fig4 = [];
end

%% Convert coordinates for visualization
% !!!! IMPORTANT - VISUALIZATION TRANSFORMATION ONLY !!!!
%
% The phase data is NEGATED here to compensate for the clockwise direction setting
% (ax.ThetaDir = 'clockwise' is set later in the code). This combination ensures:
%   - Hour labels increase clockwise (0h → 2h → 4h → 6h clockwise)
%   - Data points appear at their correct phase positions
%   - Hour labels represent "lag" (hours behind driving signal)
%
% Example: A point with phase = -30° (lagging by 30°) appears at +30° after
%          negation, showing as "2h" lag in the clockwise hour labels.
%
% WARNING: These theta values are for PLOTTING ONLY. The original phase data
%          in fT4B_phase and fT3B_phase is NOT modified and should be used for
%          any downstream analysis. Do NOT extract theta values from this plot
%          for quantitative analysis.
%
theta_T4_valid = -fT4B_phase(valid_idx) * (2*pi/360);
theta_T3_valid = -fT3B_phase(valid_idx) * (2*pi/360);
theta_T4_invalid = -fT4B_phase(invalid_idx) * (2*pi/360);
theta_T3_invalid = -fT3B_phase(invalid_idx) * (2*pi/360);

% Radius: reference_offset + log10(PAR)
% (e.g., reference_offset=2 means PAR=1 → r=2)
r_T4_valid = ones(size(theta_T4_valid)) * cfg.radial.reference_offset;  % T4 at reference
r_T3_valid = cfg.radial.reference_offset + log10(PAR(valid_idx));
r_T4_invalid = ones(size(theta_T4_invalid)) * cfg.radial.reference_offset;
r_T3_invalid = cfg.radial.reference_offset + log10(PAR(invalid_idx));

%% Get colors from config
if p.Results.Fig4ColorCoding
    % Figure 4 color scheme for T4 (three categories)
    color_T4_invalid = cfg.colors.T4_nonphysiological; % Light Blue (invalid PAR)
    color_T4_within = [0.00 0.27 0.60];  % Royal Blue (valid PAR + within Fig 4 range)
    color_T4_outside = [0.13 0.55 0.13]; % Forest Green (valid PAR + outside Fig 4 range)
    % T3 keeps default colors
    color_T3_valid = cfg.colors.T3_physiological;      % Green
    color_T3_invalid = cfg.colors.T3_nonphysiological; % Blue
else
    % Default color scheme
    color_T4_valid = cfg.colors.T4_physiological;      % Gold
    color_T3_valid = cfg.colors.T3_physiological;      % Green
    color_T4_invalid = cfg.colors.T4_nonphysiological; % Purple
    color_T3_invalid = cfg.colors.T3_nonphysiological; % Blue
end

%% Create figure and polar plot (or render into provided polaraxes for composite figures)
% The plotting block below uses bare polarplot() calls (which target the
% current axes) and later captures ax = gca. To render into a provided
% polaraxes we make it the figure's CurrentAxes BEFORE plotting, so every
% bare polarplot lands in it and gca returns it. (polaraxes does not respond
% to axes() cleanly in all releases, hence set(fig,'CurrentAxes',...).)
if ~isempty(p.Results.ParentAxes)
    pax = p.Results.ParentAxes;
    fig = ancestor(pax, 'figure');
    set(fig, 'CurrentAxes', pax);
else
    fig = figure('Position', p.Results.FigurePosition);
end

if p.Results.Fig4ColorCoding
    %% Figure 4 color coding: Split T4 into THREE categories
    % 1. Invalid PAR (non-physiological) → Light Blue
    % 2. Valid PAR + Within Figure 4 T4 range → Royal Blue
    % 3. Valid PAR + Outside Figure 4 T4 range → Forest Green

    T4_invalid_idx = invalid_idx;
    T4_valid_within_idx = valid_idx & T4_within_fig4;
    T4_valid_outside_idx = valid_idx & T4_outside_fig4;

    % Convert T4 coordinates for all three categories
    theta_T4_invalid = -fT4B_phase(T4_invalid_idx) * (2*pi/360);
    theta_T4_valid_within = -fT4B_phase(T4_valid_within_idx) * (2*pi/360);
    theta_T4_valid_outside = -fT4B_phase(T4_valid_outside_idx) * (2*pi/360);

    r_T4_invalid = ones(size(theta_T4_invalid)) * cfg.radial.reference_offset;
    r_T4_valid_within = ones(size(theta_T4_valid_within)) * cfg.radial.reference_offset;
    r_T4_valid_outside = ones(size(theta_T4_valid_outside)) * cfg.radial.reference_offset;

    % Create polar axes with first available data
    if show_np && sum(invalid_idx) > 0
        polarplot(theta_T3_invalid, r_T3_invalid, cfg.markers.style, ...
            'Color', color_T3_invalid, ...
            'MarkerSize', cfg.markers.size_T3_nonphysiological, ...
            'DisplayName', 'T3 non-physiological');
        hold on;
    elseif sum(valid_idx) > 0
        polarplot(theta_T3_valid, r_T3_valid, cfg.markers.style, ...
            'Color', color_T3_valid, ...
            'MarkerSize', cfg.markers.size_physiological, ...
            'DisplayName', 'T3 physiological');
        hold on;
    else
        polarplot([], []);
        hold on;
    end

    % Plot T3 valid if needed
    if show_np && sum(invalid_idx) > 0 && sum(valid_idx) > 0
        polarplot(theta_T3_valid, r_T3_valid, cfg.markers.style, ...
            'Color', color_T3_valid, ...
            'MarkerSize', cfg.markers.size_physiological, ...
            'DisplayName', 'T3 physiological');
    end

    % Plot T4 invalid PAR (Light Blue) - non-physiological points
    if show_np && sum(T4_invalid_idx) > 0
        polarplot(theta_T4_invalid, r_T4_invalid, cfg.markers.style, ...
            'Color', color_T4_invalid, ...
            'MarkerSize', cfg.markers.size_T4_nonphysiological, ...
            'DisplayName', 'T4 non-physiological');
    end

    % Plot T4 valid outside Figure 4 range (Forest Green)
    % Use the smaller foreground size so the light-blue (non-physiological) arc
    % behind it stays visible -- the dense green/blue rings otherwise bury it.
    if sum(T4_valid_outside_idx) > 0
        polarplot(theta_T4_valid_outside, r_T4_valid_outside, cfg.markers.style, ...
            'Color', color_T4_outside, ...
            'MarkerSize', cfg.markers.size_T4_physiological, ...
            'DisplayName', 'T4 outside Fig 4 range');
    end

    % Plot T4 valid within Figure 4 range (Royal Blue) on top
    if sum(T4_valid_within_idx) > 0
        polarplot(theta_T4_valid_within, r_T4_valid_within, cfg.markers.style, ...
            'Color', color_T4_within, ...
            'MarkerSize', cfg.markers.size_T4_physiological, ...
            'DisplayName', 'T4 within Fig 4 range');
    end

    hold off;

else
    %% Default color coding: Split by valid/invalid PAR bounds
    % Create first plot to establish polar axes (BEFORE hold on)
    % Non-physiological T3 (soft apricot/light orange) - background, normal size
    if sum(invalid_idx) > 0
        polarplot(theta_T3_invalid, r_T3_invalid, cfg.markers.style, ...
            'Color', color_T3_invalid, ...
            'MarkerSize', cfg.markers.size_T3_nonphysiological, ...
            'DisplayName', 'T3 non-physiological');
        hold on;  % NOW hold works (polar axes established)
    elseif sum(valid_idx) > 0
        % If no invalid data, start with valid T3 to create polar axes
        polarplot(theta_T3_valid, r_T3_valid, cfg.markers.style, ...
            'Color', color_T3_valid, ...
            'MarkerSize', cfg.markers.size_physiological, ...
            'DisplayName', 'T3 physiological');
        hold on;  % Polar axes established
    else
        % Edge case: no data at all, create empty polar axes
        polarplot([], []);
        hold on;
    end

    % Add remaining plots
    % Plot T3 valid only if we started with invalid
    if sum(invalid_idx) > 0 && sum(valid_idx) > 0
        polarplot(theta_T3_valid, r_T3_valid, cfg.markers.style, ...
            'Color', color_T3_valid, ...
            'MarkerSize', cfg.markers.size_physiological, ...
            'DisplayName', 'T3 physiological');
    end

    % Non-physiological T4 (faded denim/light blue) - size 12 to show through dark blue
    if sum(invalid_idx) > 0
        polarplot(theta_T4_invalid, r_T4_invalid, cfg.markers.style, ...
            'Color', color_T4_invalid, ...
            'MarkerSize', cfg.markers.size_T4_nonphysiological, ...
            'DisplayName', 'T4 non-physiological');
    end

    % Physiological T4 (royal blue/dark blue) - foreground, dialed-down size so
    % the vermilion T3 arc remains visible alongside it.
    if sum(valid_idx) > 0
        polarplot(theta_T4_valid, r_T4_valid, cfg.markers.style, ...
            'Color', color_T4_valid, ...
            'MarkerSize', cfg.markers.size_T4_physiological, ...
            'DisplayName', 'T4 physiological');
    end

    hold off;
end

%% Format plot
if ~isempty(p.Results.Title)
    title(p.Results.Title, 'FontSize', cfg.plot.title_fontsize, 'FontName', cfg.plot.axis_fontname);
end

% Set axis properties
ax = gca;
ax.FontSize = cfg.plot.axis_fontsize;
ax.FontName = cfg.plot.axis_fontname;
ax.LineWidth = cfg.plot.axis_linewidth;

% Set direction to clockwise so hours increase clockwise from 0h at east
% NOTE: This works in combination with the negated theta data (see coordinate
%       conversion section above). Together they produce clockwise hour labels
%       while keeping data at correct phase positions. FOR VISUALIZATION ONLY.
ax.ThetaDir = 'clockwise';

% Customize theta (angle) tick labels
if p.Results.UseHourLabels
    % Force theta ticks at 2-hour intervals (every 30°)
    % This ensures our hour labels align properly
    theta_positions = 0:30:330;  % [0, 30, 60, 90, ..., 330]
    ax.ThetaTick = theta_positions;

    % Convert to hour labels using our map
    hour_labels = cell(1, length(theta_positions));
    for i = 1:length(theta_positions)
        tick_str = num2str(theta_positions(i));
        if isKey(cfg.labels.hour_map, tick_str)
            hour_labels{i} = cfg.labels.hour_map(tick_str);
        else
            % Fallback: convert degrees to hours (1 hr = 15°)
            hours = mod(theta_positions(i) / 15, 24);
            hour_labels{i} = sprintf('%.0fh', hours);
        end
    end
    ax.ThetaTickLabel = hour_labels;
else
    % Show as degrees with ° symbol
    currentTicks = ax.ThetaTick;
    modifiedLabels = arrayfun(@(x) ...
        [num2str(x - 360*(x > 180 && x ~= 180)) char(176)], ...
        currentTicks, 'UniformOutput', false);
    ax.ThetaTickLabel = modifiedLabels;
end

% Customize radial (R) tick labels - show actual PAR values
if cfg.radial.auto_detect
    % Use auto-detected radii (all circles drawn)
    ax.RTick = radii;

    % Only label interior circles (not innermost or outermost)
    if length(ratio_labels) > 2
        % Hide first (innermost) and last (outermost) labels
        labeled_ratios = ratio_labels;
        labeled_ratios{1} = '';      % Hide innermost (e.g., 0.01)
        labeled_ratios{end} = '';    % Hide outermost (e.g., 10000)
        ax.RTickLabel = labeled_ratios;
    else
        % If only 2-3 ticks total, label all of them
        ax.RTickLabel = ratio_labels;
    end

    ax.RLim = [0, max(radii)];  % Outermost circle IS the boundary
else
    % Fallback: show log10 values
    customRTicks = ax.RTick;
    customRTicks = customRTicks(customRTicks > 0); % Exclude origin
    ax.RTick = customRTicks;

    % Subtract reference_offset to show log10(PAR)
    customLabels = arrayfun(@(r) num2str(r - cfg.radial.reference_offset), ...
        customRTicks, 'UniformOutput', false);
    ax.RTickLabel = customLabels;
end

%% Apply compass-plot-style colors and positioning
% Theta (hour) axis - Dark Charcoal
ax.ThetaColor = cfg.labels.hour_color;
ax.ThetaAxis.FontSize = cfg.labels.hour_fontsize;

% R-axis positioning and font size
ax.RAxisLocation = cfg.labels.radial_angle;  % Position at 15h (225°)
ax.RAxis.FontSize = cfg.labels.radial_fontsize;

% Grid styling - use MATLAB's built-in polar grid
ax.GridColor = cfg.colors.grid_lines;          % Light gray grid
ax.GridLineStyle = '-';                         % Solid lines
ax.LineWidth = cfg.plot.grid_linewidth;        % Grid line width
ax.GridAlpha = 1;                               % Fully opaque grid

% Keep axis colors consistent (dark charcoal)
ax.RColor = cfg.labels.hour_color;             % Match theta axis color
ax.ThetaColor = cfg.labels.hour_color;         % Dark charcoal

%% Save if requested
if ~isempty(p.Results.SaveAs)
    saveas(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end

%% Helper function for inline if-else
function result = ifelse(condition, true_val, false_val)
    if condition
        result = true_val;
    else
        result = false_val;
    end
end
