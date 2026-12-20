function fig = plot_phase_relationship(results, varargin)
% PLOT_PHASE_RELATIONSHIP Plot T3 vs T4 phase for valid points, colored by PAR
%
% Shows the relationship between fT3B and fT4B phases for physiologically
% valid points (within bounds), with color indicating whether PAR > 1 (teal)
% or PAR <= 1 (purple). Corresponds to paper Figure 4d.
%
% Syntax:
%   fig = plot_phase_relationship(results)
%   fig = plot_phase_relationship(results, 'Bounds', bounds)
%   fig = plot_phase_relationship(..., 'Title', 'My Plot')
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds'  - Bounds structure (default: config_filtering_bounds())
%   'Config'  - Config structure (default: config_phase_relationship())
%   'Title'   - Plot title (default: '')
%   'SaveAs'  - Filename to save (.fig) (default: '', no save)
%   'FigurePosition' - Figure position [x y width height] (default: from config)
%   'XInterval' - X-axis tick interval in degrees (default: 15 for 1h intervals)
%   'BlankOutermostYTick' - Hide the Y tick label furthest from 0h, keeping
%                    the tick mark itself (default: false; Figure 5C/5C use true)
%   'ColorBy' - 'PARSplit' (default): two colours, PAR <= 1 / PAR > 1.
%               'PARGradient': one shade per point on a purple -> grey -> teal
%               PAR scale with a colorbar (Figures 3D, 5C, 6C since 2026-10-08).
%               'ConvShare': shade by the fair-split share of the fT3 rhythm
%               made by conversion (grey = synthesis, orange = conversion);
%               see compute_fT3_source_contributions.
%   'ShowColorbar' - Draw the colorbar in the gradient modes (default: true)
%
% Outputs:
%   fig - Figure handle
%
% VISUALIZATION NOTES:
%   - Hour axis: Continuous 0-24h (positive degrees shifted by -360°)
%   - Marker style: Dots (size 36) for dense data
%   - Legend: Custom filled circles for better visibility
%   - Legend labels: "1 < PAR ≤ 3" and "1/3 ≤ PAR ≤ 1" (full range)
%   - Adaptive tick intervals (same as Figures 3a/3b)
%
% Example:
%   % Figure 4d: Phase relationship for valid points
%   fig = plot_phase_relationship(results, ...
%       'SaveAs', 'outputs/Figure_4d_phase_relationship.fig');
%
% See also: run_bode_monte_carlo, config_filtering_bounds, config_phase_relationship

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Config', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'FigurePosition', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'XInterval', 15, @isnumeric);  % Default 15° = 1h intervals
addParameter(p, 'XAxisMode', 'fixed', @(x) ismember(x, {'auto', 'fixed'}));  % X-axis mode
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render into existing axes (for composite figures)
addParameter(p, 'BlankOutermostYTick', false, @islogical);  % Hide the Y tick label furthest from 0h (Figure 5C, 5C)
addParameter(p, 'ColorBy', 'PARSplit', @(x) ismember(x, {'PARSplit', 'PARGradient', 'ConvShare'}));
addParameter(p, 'ShowColorbar', true, @islogical);
parse(p, results, varargin{:});

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

% Get config
if isempty(p.Results.Config)
    cfg = config_phase_relationship();
else
    cfg = p.Results.Config;
end

% Figure position
if isempty(p.Results.FigurePosition)
    fig_pos = cfg.plot.figure_position;
else
    fig_pos = p.Results.FigurePosition;
end

%% Extract data from results structure
fT4B_phase = results.outputs.phase_change.fT4B;
fT3B_phase = results.outputs.phase_change.fT3B;

% Calculate PAR if not already in derived
if isfield(results, 'derived') && isfield(results.derived, 'fT3_to_fT4_ratio')
    PAR = results.derived.fT3_to_fT4_ratio;
else
    % Calculate from percentage changes
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    PAR = fT3B_pct ./ fT4B_pct;
end

%% Filter for physiologically valid points
% Must satisfy BOTH phase and ratio bounds
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR >= bounds.ratio_min & ...
               PAR <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points: %d/%d (%.1f%%) within physiological bounds\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Split valid points by PAR threshold (PAR = 1)
PAR_high_idx = valid_idx & (PAR > 1);   % Blue - T3 dominates
PAR_low_idx = valid_idx & (PAR <= 1);   % Red - T4 dominates

fprintf('  PAR > 1 (T3 dominates): %d points\n', sum(PAR_high_idx));
fprintf('  PAR <= 1 (T4 dominates): %d points\n', sum(PAR_low_idx));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_phase_relationship:NoValidPoints', ...
        'No points within physiological bounds. Skipping Figure 4d.');
    fig = [];
    return;
end

%% Use original phase values for symmetric -12h to +12h display
fT4B_phase_display = fT4B_phase;
fT3B_phase_display = fT3B_phase;

%% Create figure (or render into provided axes for composite figures)
if ~isempty(p.Results.ParentAxes)
    ax = p.Results.ParentAxes;
    fig = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so unqualified plot calls land in it
else
    fig = figure('Position', fig_pos);
end

color_by = p.Results.ColorBy;
if ~strcmp(color_by, 'PARSplit')
    % One scatter, one shade per point, drawn in random order so no shade
    % sits on top just because of where it falls in the sample list.
    idx = find(valid_idx);
    if strcmp(color_by, 'PARGradient')
        shade = log10(PAR(idx));
        [cmap, clim_val] = par_gradient_colormap(bounds);
    else
        src = compute_fT3_source_contributions(results, bounds);
        shade = src.conv_share;                 % same order as find(valid_idx)
        sc = config_pbk_analysis().visualization.colors.source;
        cmap = interp1([0 0.5 1], [sc.DNS; 0.85 0.85 0.85; sc.IC], linspace(0, 1, 256));
        clim_val = [0 1];
    end
    order = randperm(numel(idx));
    scatter(fT4B_phase_display(idx(order)), fT3B_phase_display(idx(order)), ...
        cfg.markers.size, shade(order), cfg.markers.style, 'HandleVisibility', 'off');
    colormap(gca, cmap); clim(gca, clim_val);
    if p.Results.ShowColorbar
        if strcmp(color_by, 'PARGradient')
            add_par_colorbar(gca);
        else
            add_conv_share_colorbar(gca);
        end
    end
    cfg.plot.show_legend = false;   % the colorbar is the key
elseif sum(PAR_high_idx) > 0
    % Plot PAR > 1 (teal) - data points with dot markers
    scatter(fT4B_phase_display(PAR_high_idx), fT3B_phase_display(PAR_high_idx), ...
        cfg.markers.size, cfg.colors.PAR_high, cfg.markers.style, ...
        'HandleVisibility', 'off');  % Don't include in legend
end
hold on;

% Plot PAR <= 1 (purple) - data points with dot markers
if strcmp(color_by, 'PARSplit') && sum(PAR_low_idx) > 0
    scatter(fT4B_phase_display(PAR_low_idx), fT3B_phase_display(PAR_low_idx), ...
        cfg.markers.size, cfg.colors.PAR_low, cfg.markers.style, ...
        'HandleVisibility', 'off');  % Don't include in legend
end

% Create invisible dummy plots with circle markers for legend
h_high = plot(NaN, NaN, 'o', 'MarkerSize', 12, ...
    'MarkerFaceColor', cfg.colors.PAR_high, ...
    'MarkerEdgeColor', cfg.colors.PAR_high, ...
    'DisplayName', '1 < PAR \leq 3');

h_low = plot(NaN, NaN, 'o', 'MarkerSize', 12, ...
    'MarkerFaceColor', cfg.colors.PAR_low, ...
    'MarkerEdgeColor', cfg.colors.PAR_low, ...
    'DisplayName', '1/3 \leq PAR \leq 1');

hold off;

%% Formatting
xlabel('{\itfT4} phase (h)', ...
    'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, ...
    'Color', cfg.colors.axis_labels);

ylabel('{\itfT3} phase (h)', ...
    'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, ...
    'Color', cfg.colors.axis_labels);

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
box on;

if cfg.plot.show_grid
    grid on;
end

if cfg.plot.show_legend
    lgd = legend('Location', cfg.plot.legend_location);
    lgd.FontSize = cfg.font.tick_size;   % Match axis tick font size
    lgd.FontName = cfg.font.family;      % Match axis font family
    lgd.TextColor = cfg.colors.tick_labels;  % Match axis color
    lgd.EdgeColor = cfg.colors.tick_labels;  % Match axis box color
    lgd.LineWidth = global_cfg.visualization.line_width;  % Match axis line width
    % Fixed position is tuned for a standalone figure; in composite (ParentAxes)
    % mode it would be figure-normalized and jump out of the tile, so rely on
    % 'Location' there instead.
    if isempty(p.Results.ParentAxes)
        lgd.Position = [0.5968, 0.1365, 0.2778, 0.0926];  % Fixed position (standalone)
        lgd.ItemTokenSize = [120, 18];  % Wide marker sample for the large standalone figure
    else
        % Composite mode: keep the legend small so it fits inside the tile.
        lgd.FontSize = max(5, cfg.font.tick_size - 2);
        lgd.ItemTokenSize = [10, 8];    % Compact marker sample (default is [30,18])
    end
end

% Y-axis: Auto-fit to data range first (constrained fT3B phase)
axis tight;
y_lim = ylim;
ylim([max(y_lim(1), -180), min(y_lim(2), 180)]);  % Clamp to ±12h max

% Y-axis: Adaptive ticks based on data range
y_current_lim = ylim;
y_interval = 15;  % 1h intervals
y_tick_degrees = floor(y_current_lim(1)/y_interval)*y_interval : y_interval : ceil(y_current_lim(2)/y_interval)*y_interval;
% Ensure 0 h is always a visible tick: extend the (tight-fit) axis limits so
% they span out to the rounded tick range instead of clipping at the raw data
% bounding box, which can otherwise cut off the 0 tick even though it was
% just computed above (e.g. data spanning -3.2h to -0.7h never reaches 0).
ylim([min(y_current_lim(1), y_tick_degrees(1)), max(y_current_lim(2), y_tick_degrees(end))]);
y_tick_hours = y_tick_degrees / 15;
y_tick_labels = arrayfun(@(h) sprintf('%g', h), y_tick_hours, 'UniformOutput', false);
% Blank the outermost tick's label (furthest from 0h): it sits right at the
% tight-fit axis edge and crowds against the plot box corner (Figure 5C and
% Figure 6C). The tick mark itself is kept, only the text is hidden.
% (This used to note that Figure 4D keeps its outermost label; Figure 4 lost
% its phase-relationship panel in the 2026-09-12 three-panel reduction and no
% longer calls this function at all.)
if p.Results.BlankOutermostYTick && numel(y_tick_labels) > 1
    [~, outermost_idx] = max(abs(y_tick_degrees));
    y_tick_labels{outermost_idx} = '';
end
ax.YTick = y_tick_degrees;
ax.YTickLabel = y_tick_labels;

% X-axis: Mode-dependent (auto or fixed)
if strcmp(p.Results.XAxisMode, 'auto')
    % Auto mode: Fit to data range (like Y-axis)
    x_lim = xlim;
    xlim([max(x_lim(1), -180), min(x_lim(2), 180)]);  % Clamp to ±12h max

    % Adaptive ticks based on data range
    x_current_lim = xlim;
    x_interval = p.Results.XInterval;  % Use specified interval
    x_tick_degrees = floor(x_current_lim(1)/x_interval)*x_interval : x_interval : ceil(x_current_lim(2)/x_interval)*x_interval;
    % Ensure 0 h is always a visible tick (same rationale as the Y-axis above).
    xlim([min(x_current_lim(1), x_tick_degrees(1)), max(x_current_lim(2), x_tick_degrees(end))]);
    x_tick_hours = x_tick_degrees / 15;
    x_tick_labels = arrayfun(@(h) sprintf('%g', h), x_tick_hours, 'UniformOutput', false);
    % Blank the outermost tick's label (furthest from 0h), same rationale as
    % the Y-axis above (Figure 4D).
    if numel(x_tick_labels) > 1
        [~, outermost_idx] = max(abs(x_tick_degrees));
        x_tick_labels{outermost_idx} = '';
    end
    ax.XTick = x_tick_degrees;
    ax.XTickLabel = x_tick_labels;
else
    % Fixed mode: limits clamped to +/-12h (matches Figure 6 panels D-F/B).
    % 15 deg = 1h, so -180 deg = -12h, 180 deg = 12h.
    xlim([-180, 180]);

    % Fixed tick positions at 3h intervals (45° = 3h, like Figure 2G)
    x_tick_degrees = -180:45:180;  % -12:3:12 hours
    x_tick_hours = x_tick_degrees / 15;
    x_tick_labels = arrayfun(@(h) sprintf('%g', h), x_tick_hours, 'UniformOutput', false);
    ax.XTick = x_tick_degrees;
    ax.XTickLabel = x_tick_labels;
end

%% Save if requested
if ~isempty(p.Results.SaveAs)
    saveas(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end
