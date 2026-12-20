function fig = plot_parameter_distribution_2d(results, varargin)
% PLOT_PARAMETER_DISTRIBUTION_2D Plot 2D parameter distribution colored by PAR
%
% Shows relationship between beta_T4_de_novo and beta_intrathyroidal for
% physiologically valid outputs. Colored by PAR ratio. Corresponds to paper
% Figure 4f.
%
% Syntax:
%   fig = plot_parameter_distribution_2d(results)
%   fig = plot_parameter_distribution_2d(results, 'Bounds', bounds)
%   fig = plot_parameter_distribution_2d(..., 'Title', 'My Plot')
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds'  - Bounds structure (default: config_filtering_bounds())
%   'Config'  - Config structure (default: config_parameter_distribution_2d())
%   'Title'   - Plot title (default: '')
%   'SaveAs'  - Filename to save (.fig) (default: '', no save)
%   'FigurePosition' - Figure position [x y width height] (default: from config)
%   'ColorBy' - 'PARSplit' (default): two colours, PAR <= 1 / PAR > 1.
%               'PARGradient': one shade per point on a purple -> grey -> teal
%               PAR scale with a colorbar (Figure 4D since 2026-10-08).
%
% Outputs:
%   fig - Figure handle
%
% Example:
%   % Figure 4f: 2D parameter distribution (beta_T4 vs beta_intrathyroidal)
%   fig = plot_parameter_distribution_2d(results, ...
%       'SaveAs', 'outputs/Figure_4f_parameter_distribution_2d.fig');
%
% See also: run_bode_monte_carlo, config_filtering_bounds, config_parameter_distribution_2d

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Config', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'FigurePosition', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render into existing axes (for composite figures)
addParameter(p, 'XLimMin', [], @(x) isempty(x) || (isscalar(x) && x > 0));  % Pull the left edge in from the enclosing decade (Figure 4C: 0.5)
addParameter(p, 'ColorBy', 'PARSplit', @(x) ismember(x, {'PARSplit', 'PARGradient'}));
parse(p, results, varargin{:});

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

% Get config
if isempty(p.Results.Config)
    cfg = config_parameter_distribution_2d();
else
    cfg = p.Results.Config;
end

% Figure position
if isempty(p.Results.FigurePosition)
    fig_pos = cfg.plot.figure_position;
else
    fig_pos = p.Results.FigurePosition;
end

%% Extract parameters from results
% Handle both new format (mc_params) and legacy format (inputs.amplitudes/phases)
if isfield(results, 'mc_params')
    % New format (from run_bode_monte_carlo directly)
    beta_T4 = results.mc_params.amplitudes.beta_T4_de_novo_synthesis_fold;
    beta_conv = results.mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
elseif isfield(results, 'inputs')
    % Legacy format (from load_monte_carlo_results with conversion)
    beta_T4 = results.inputs.amplitudes.beta_T4_de_novo_synthesis_fold;
    beta_conv = results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
else
    error('Cannot extract parameters: results structure has neither mc_params nor inputs field');
end

%% Extract outputs to determine validity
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

%% Filter for physiologically valid points (same as Figure 4d)
% Must satisfy BOTH phase and ratio bounds
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR >= bounds.ratio_min & ...
               PAR <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points: %d/%d (%.1f%%) within physiological bounds\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Split valid points by PAR threshold (PAR = 1)
PAR_high_idx = valid_idx & (PAR > 1);   % Teal - T3 dominates
PAR_low_idx = valid_idx & (PAR <= 1);   % Purple - T4 dominates

fprintf('  PAR > 1 (T3 dominates): %d points\n', sum(PAR_high_idx));
fprintf('  PAR <= 1 (T4 dominates): %d points\n', sum(PAR_low_idx));

% Report beta ranges for valid points
fprintf('  β(T4 de novo) range: [%.3f, %.3f]\n', ...
    min(beta_T4(valid_idx)), max(beta_T4(valid_idx)));
fprintf('  β(intrathyroidal) range: [%.3f, %.3f]\n', ...
    min(beta_conv(valid_idx)), max(beta_conv(valid_idx)));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_parameter_distribution_2d:NoValidPoints', ...
        'No points within physiological bounds. Skipping Figure 4f.');
    fig = [];
    return;
end

%% Create figure (or render into provided axes for composite figures)
if ~isempty(p.Results.ParentAxes)
    ax = p.Results.ParentAxes;
    fig = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so unqualified plot calls land in it
else
    fig = figure('Position', fig_pos);
end

use_gradient = strcmp(p.Results.ColorBy, 'PARGradient');
if use_gradient
    % One shade per point, random draw order (no shade on top by construction)
    idx = find(valid_idx);
    idx = idx(randperm(numel(idx)));
    [cmap, clim_val] = par_gradient_colormap(bounds);
    scatter(beta_T4(idx), beta_conv(idx), cfg.markers.size, log10(PAR(idx)), ...
        cfg.markers.style, 'HandleVisibility', 'off');
    colormap(gca, cmap); clim(gca, clim_val);
    add_par_colorbar(gca);
    cfg.plot.show_legend = false;   % the colorbar is the key
elseif sum(PAR_low_idx) > 0
    % Plot PAR <= 1 (purple) - data points with dot markers
    scatter(beta_T4(PAR_low_idx), beta_conv(PAR_low_idx), ...
        cfg.markers.size, cfg.colors.PAR_low, cfg.markers.style, ...
        'HandleVisibility', 'off');  % Don't include in legend
end
hold on;

% Plot PAR > 1 (teal) - data points with dot markers
if ~use_gradient && sum(PAR_high_idx) > 0
    scatter(beta_T4(PAR_high_idx), beta_conv(PAR_high_idx), ...
        cfg.markers.size, cfg.colors.PAR_high, cfg.markers.style, ...
        'HandleVisibility', 'off');  % Don't include in legend
end

% Create invisible dummy plots with circle markers for legend
h_low = plot(NaN, NaN, 'o', 'MarkerSize', 12, ...
    'MarkerFaceColor', cfg.colors.PAR_low, ...
    'MarkerEdgeColor', cfg.colors.PAR_low, ...
    'DisplayName', '1/3 \leq PAR \leq 1');

h_high = plot(NaN, NaN, 'o', 'MarkerSize', 12, ...
    'MarkerFaceColor', cfg.colors.PAR_high, ...
    'MarkerEdgeColor', cfg.colors.PAR_high, ...
    'DisplayName', '1 < PAR \leq 3');

hold off;

%% Formatting
xlabel(param_label('beta', 'DNS'), ...  % DNS = de novo synthesis (paper-wide abbreviation)
    'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, ...
    'Color', cfg.colors.axis_labels);

ylabel(param_label('beta', 'IC'), ...      % IC = intrathyroidal conversion (paper-wide abbreviation)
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

% Log scale for both beta axes (X and Y)
set(ax, 'XScale', 'log', 'YScale', 'log');
ax.XMinorGrid = 'off';  % Show only major grid lines (10^1, 10^2, etc.)
ax.YMinorGrid = 'off';

% Auto-fit axes to plotted data, then round the log limits OUT to whole
% decades. With bare `axis tight` the limits land on the data extremes, so a
% max of e.g. 997.5 puts 10^3 outside XLim and MATLAB drops that tick entirely
% -- the axis then stops at 10^2 and reads as if the data did too. Snapping to
% the enclosing decade keeps every decade tick labelled without hiding data.
axis tight;
snap_log_axis_to_decades(ax, 'X');
snap_log_axis_to_decades(ax, 'Y');

% Optional tighter left edge. Snapping to whole decades rounds the lower limit
% down to the enclosing decade, which for beta data starting at ~0.93 means the
% axis opens at 0.1 and nearly a full decade of empty space pads the left of
% the plot. 'XLimMin' pulls that edge in to a caller-chosen value (Figure 4C
% uses 0.5). The tick at the next decade up is kept, so the axis still reads in
% powers of 10; only the dead margin is removed.
if ~isempty(p.Results.XLimMin)
    x_min = p.Results.XLimMin;
    data_x_min = min(beta_T4(valid_idx));
    if x_min > data_x_min
        error(['XLimMin (%g) is above the lowest plotted beta (%g); ' ...
               'that would clip data off the axis.'], x_min, data_x_min);
    end
    ax.XLim(1) = x_min;
    ax.XTick = ax.XTick(ax.XTick >= x_min);
end

% Only the labelled decades carry ticks (see the ratio plot for why: minor
% ticks at 2..9 per decade merge into a band once limits snap to decades).
ax.XAxis.MinorTick = 'off';
ax.YAxis.MinorTick = 'off';

% Y-tick labels as 10^X powers. The lowest one is kept: it is a real data
% boundary (beta IC bottoms out at exactly 1e-3) and, with the x-axis no longer
% extending to 0.1, the bottom-left corner has room for it. It was blanked
% while both axes ran to their full decade and the two corner labels collided.
y_exponents = round(log10(ax.YTick));
y_tick_labels = arrayfun(@(e) sprintf('10^{%d}', e), y_exponents, 'UniformOutput', false);
ax.YTickLabel = y_tick_labels;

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
        % Composite mode: hold the legend text at the config tick size like
        % every other font in the figure -- fonts are set by config, not shrunk
        % to buy space. Room is made by the compact marker sample instead.
        lgd.FontSize = cfg.font.tick_size;
        lgd.ItemTokenSize = [10, 8];    % Compact marker sample (default is [30,18])
    end
end

%% Save if requested
if ~isempty(p.Results.SaveAs)
    saveas(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end

%% ------------------------------------------------------------------------
function snap_log_axis_to_decades(ax, which_axis)
% SNAP_LOG_AXIS_TO_DECADES Round a log axis out to whole powers of 10.
%
% Expands the limits to the enclosing decades and puts one tick on each, so the
% top and bottom decade labels are always present. No-op on a linear axis.
%
% Inputs:
%   ax         - Axes handle
%   which_axis - 'X' or 'Y'

if ~strcmp(get(ax, [which_axis 'Scale']), 'log')
    return;   % linear axis: leave it to `axis tight`
end

lim = get(ax, [which_axis 'Lim']);
if any(lim <= 0) || any(~isfinite(lim))
    return;   % non-positive limits cannot be snapped on a log axis
end

lo = floor(log10(lim(1)));
hi = ceil(log10(lim(2)));
set(ax, [which_axis 'Lim'], [10^lo, 10^hi]);
set(ax, [which_axis 'Tick'], 10.^(lo:hi));

end
