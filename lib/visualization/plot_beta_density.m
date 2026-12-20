function [fig1, fig2, fig4, stats] = plot_beta_density(results, varargin)
% PLOT_BETA_DENSITY 2D histogram (density) counterpart of Figure 6 panels G/H/I
%
% Figure 6 panels G, H and I are log-log scatters of the three pairwise beta
% amplitudes, with points split into Royal Blue (T4 phase within the Figure 4
% T4 phase range) and Forest Green (outside it). At a million samples the two
% clouds overplot: whichever group is drawn last hides the other, and the dense
% core saturates. This function bins the same data with HISTCOUNTS2 in log10
% space and renders each group as a density map, so relative occupancy is
% visible where the scatter is opaque.
%
% The point selection and blue/green categorization are identical to
% PLOT_BETA_DISTRIBUTIONS, so panel-for-panel these correspond to G, H and I.
%
% Syntax:
%   [fig1, fig2, fig4] = plot_beta_density(results)
%   [...] = plot_beta_density(results, 'Bounds', bounds)
%   [...] = plot_beta_density(..., 'Group', 'within')
%   [..., stats] = plot_beta_density(...)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo, or a
%             path to a .mat file (loaded with PHASE_MOD applied)
%
% Optional Name-Value Pairs:
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'Config'       - Config structure (default: config_beta_density())
%   'Group'        - Which group to render (default: 'both')
%                      'within'  - only points within the Fig 4 T4 range (blue)
%                      'outside' - only points outside it (green)
%                      'both'    - side-by-side blue and green maps per panel
%   'FigurePosition' - Figure position [x y w h] (default: from config)
%   'Fig4DataPath' - Path to Figure 4 data (default: data/paper/figure_4_simulation.mat)
%   'ParentAxes'   - Axes array to render into, for composite figures. Needs 3
%                    axes for a single Group, or 6 for 'both' (ordered
%                    [G_within G_outside H_within H_outside I_within I_outside]).
%                    Empty => create standalone figures.
%
% Outputs:
%   fig1  - Panel G density: X = intrathyroidal, Y = extrathyroidal
%   fig2  - Panel H density: X = de novo,        Y = intrathyroidal
%   fig4  - Panel I density: X = de novo,        Y = extrathyroidal
%   stats - Struct with the bin edges, count matrices and occupancy summary for
%           each panel, so the density can be inspected numerically as well as
%           visually (see the 'panels' field).
%
% Colors (matching plot_beta_distributions):
%   Royal Blue   [0.00 0.27 0.60]: T4 phase within the Figure 4 T4 phase range
%   Forest Green [0.13 0.55 0.13]: T4 phase outside it
%   Each is rendered as a white -> group-color density ramp.
%
% Example:
%   % Standalone density panels from the Figure 6 dataset
%   results = load_monte_carlo_results('data/paper/figure_6_simulation.mat', ...
%       'ApplyPhaseMod', true);
%   [g, h, i] = plot_beta_density(results);
%
% See also: plot_beta_distributions, generate_figure_6, config_beta_density,
%           inspect_beta_density

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @(x) isstruct(x) || ischar(x) || isstring(x));
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Config', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Group', 'both', @(x) ismember(x, {'within', 'outside', 'both'}));
addParameter(p, 'FigurePosition', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || all(isgraphics(x, 'axes')));
parse(p, results, varargin{:});

results = p.Results.results;
group_mode = p.Results.Group;

% Two maps per panel in 'both' mode, one otherwise.
n_maps_per_panel = 1 + strcmp(group_mode, 'both');

% Composite mode: render into caller-provided tiles.
parent_axes = p.Results.ParentAxes;
composite_mode = ~isempty(parent_axes);
if composite_mode
    expected_axes = 3 * n_maps_per_panel;
    if numel(parent_axes) ~= expected_axes
        error('plot_beta_density:BadParentAxes', ...
            'Group ''%s'' needs %d ParentAxes, got %d.', ...
            group_mode, expected_axes, numel(parent_axes));
    end
end

%% Load results if a filename was given (mirrors generate_figure_6)
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
end

%% Configs and bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

if isempty(p.Results.Config)
    cfg = config_beta_density();
else
    cfg = p.Results.Config;
end

if isempty(p.Results.FigurePosition)
    fig_pos = cfg.plot.figure_position;
else
    fig_pos = p.Results.FigurePosition;
end

%% Resolve the Figure 4 data path (absolute, so root or workflows/ both work)
fig4_path = resolve_fig4_path(p.Results.Fig4DataPath);

%% Select the same valid, categorized points that Figure 6 G/H/I plot
sel = select_beta_groups(results, bounds, fig4_path);

%% Panel definitions -- axis pairs match Figure 6 G, H, I exactly
panels = struct( ...
    'letter', {'G', 'H', 'I'}, ...
    'x', {sel.beta_intrathyroidal, sel.beta_de_novo, sel.beta_de_novo}, ...
    'y', {sel.beta_extrathyroidal, sel.beta_intrathyroidal, sel.beta_extrathyroidal}, ...
    'xlabel', {'\beta (IC)', ...
               '\beta (DNS)', ...
               '\beta (DNS)'}, ...
    'ylabel', {'\beta (EC)', ...
               '\beta (IC)', ...
               '\beta (EC)'});

% Which groups to draw, in draw order, with their colors.
switch group_mode
    case 'within'
        groups = struct('mask', {sel.within_fig4}, ...
                        'color', {cfg.colors.within_fig4}, ...
                        'name', {'within Fig 4 T4 range'});
    case 'outside'
        groups = struct('mask', {sel.outside_fig4}, ...
                        'color', {cfg.colors.outside_fig4}, ...
                        'name', {'outside Fig 4 T4 range'});
    otherwise
        groups = struct('mask', {sel.within_fig4, sel.outside_fig4}, ...
                        'color', {cfg.colors.within_fig4, cfg.colors.outside_fig4}, ...
                        'name', {'within Fig 4 T4 range', 'outside Fig 4 T4 range'});
end

%% Build and render each panel
figs = gobjects(1, 3);
stats = struct('group_mode', group_mode, ...
               'n_valid', sel.n_valid, ...
               'n_within', sum(sel.within_fig4), ...
               'n_outside', sum(sel.outside_fig4), ...
               'fig4_T4_range', [sel.fig4_T4_min sel.fig4_T4_max], ...
               'n_bins', cfg.bins.n_bins, ...
               'panels', struct([]));

for ip = 1:3
    panel = panels(ip);

    % Bin edges live in log10 space because the panels are log-log. Pooling the
    % groups (shared_edges) keeps the blue and green maps cell-for-cell
    % comparable; otherwise each group auto-scales to its own extent.
    if cfg.bins.shared_edges
        edge_mask = sel.within_fig4 | sel.outside_fig4;
    else
        edge_mask = [];   % per-group, computed inside the group loop
    end

    if composite_mode
        fig = ancestor(parent_axes(1), 'figure');
    else
        fig = figure('Position', fig_pos, 'Color', 'w');
        tiledlayout(fig, 1, n_maps_per_panel, ...
            'TileSpacing', 'loose', 'Padding', 'compact');
    end
    figs(ip) = fig;

    panel_stats = struct('letter', panel.letter, ...
                         'xlabel', panel.xlabel, ...
                         'ylabel', panel.ylabel, ...
                         'groups', struct([]));

    for ig = 1:numel(groups)
        mask = groups(ig).mask;

        if cfg.bins.shared_edges
            [x_edges, y_edges] = build_log_edges( ...
                panel.x(edge_mask), panel.y(edge_mask), cfg);
        else
            [x_edges, y_edges] = build_log_edges( ...
                panel.x(mask), panel.y(mask), cfg);
        end

        % HISTCOUNTS2 on log10 of the data: a bin is square in log space.
        counts = histcounts2(log10(panel.x(mask)), log10(panel.y(mask)), ...
            x_edges, y_edges);

        % Target axes for this map.
        if composite_mode
            ax = parent_axes((ip - 1) * n_maps_per_panel + ig);
        else
            ax = nexttile;
        end

        draw_density_map(ax, x_edges, y_edges, counts, groups(ig), panel, cfg);

        group_stats = struct( ...
            'name', groups(ig).name, ...
            'color', groups(ig).color, ...
            'n_points', sum(mask), ...
            'x_edges_log10', x_edges, ...
            'y_edges_log10', y_edges, ...
            'counts', counts, ...
            'n_occupied_bins', nnz(counts), ...
            'n_total_bins', numel(counts), ...
            'max_bin_count', max(counts(:)));
        if isempty(panel_stats.groups)
            panel_stats.groups = group_stats;
        else
            panel_stats.groups(end + 1) = group_stats; %#ok<AGROW>
        end

        fprintf(['Panel %s (%s): %d points -> %d/%d bins occupied ' ...
                 '(%.1f%%), max bin = %d\n'], ...
            panel.letter, groups(ig).name, sum(mask), nnz(counts), ...
            numel(counts), 100 * nnz(counts) / numel(counts), max(counts(:)));
    end

    if isempty(stats.panels)
        stats.panels = panel_stats;
    else
        stats.panels(end + 1) = panel_stats;
    end
end

fig1 = figs(1);
fig2 = figs(2);
fig4 = figs(3);

fprintf('Beta density panels (G, H, I) generated successfully\n');

end


% ========================================================================
function [x_edges, y_edges] = build_log_edges(x, y, cfg)
% BUILD_LOG_EDGES Bin edges in log10 space, padded so extremes are not clipped.
%
% Returns n_bins+1 edges per axis. Both axes get the same bin COUNT, so bins are
% square in log space, but each axis spans its own data range.

pad = cfg.bins.edge_pad_decades;
n_bins = cfg.bins.n_bins;

x_edges = padded_edges(log10(x), pad, n_bins);
y_edges = padded_edges(log10(y), pad, n_bins);

end


% ========================================================================
function edges = padded_edges(v, pad, n_bins)
% PADDED_EDGES Linear edges over finite v, padded by `pad` decades each side.
%
% log10 of a zero or negative beta is -Inf or complex; those cannot be binned on
% a log axis, so they are excluded here rather than silently poisoning min/max.

v = v(isfinite(v));

if isempty(v)
    % Nothing finite to bin -- return a degenerate but valid edge vector so the
    % caller still produces an (empty) map instead of erroring.
    edges = linspace(-1, 1, n_bins + 1);
    return;
end

lo = min(v);
hi = max(v);

if lo == hi
    % Single-valued axis: open a symmetric window so histcounts2 has width.
    lo = lo - 0.5;
    hi = hi + 0.5;
end

edges = linspace(lo - pad, hi + pad, n_bins + 1);

end


% ========================================================================
function draw_density_map(ax, x_edges, y_edges, counts, group, panel, cfg)
% DRAW_DENSITY_MAP Render one binned count matrix as an image on log-log axes.
%
% The bins were computed in log10 space, so the map is drawn against log10 tick
% positions and the tick LABELS are relabeled as decades (10^-2 etc). This keeps
% the panel visually equivalent to the log-scale scatter it replaces without
% putting a log scale on an image, which MATLAB renders unevenly.

% Bin centers in log10 space (IMAGESC places pixel centers at these).
x_centers = x_edges(1:end-1) + diff(x_edges) / 2;
y_centers = y_edges(1:end-1) + diff(y_edges) / 2;

% histcounts2 returns counts as [x-bins x y-bins]; imagesc wants rows = Y.
c = counts';

% Color scaling. The dense wedge is orders of magnitude above its tails, so
% linear scaling flattens everything outside the core into one color.
switch cfg.colors.scale
    case 'log'
        c_display = log10(c);
        c_display(c == 0) = NaN;              % keep empty bins out of the range
        cbar_label = 'log_{10}(count)';
    otherwise
        c_display = double(c);
        c_display(c == 0 & cfg.colors.blank_empty_bins) = NaN;
        cbar_label = 'count';
end

imagesc(ax, x_centers, y_centers, c_display);

set(ax, 'YDir', 'normal');   % imagesc flips Y by default; restore data order

% imagesc pins DataAspectRatio to 1:1, which in log space squashes the panel
% into a narrow column instead of filling the frame. Release it so the axes
% fill their position box like every other Figure 6 scatter panel.
axis(ax, 'normal');
set(ax, 'DataAspectRatioMode', 'auto', 'PlotBoxAspectRatioMode', 'auto');

% White -> group color ramp, so the densest bin matches the scatter's hue.
colormap(ax, white_to_color(group.color, cfg.colors.n_colormap_levels));

% Empty bins are drawn white via MATLAB's NaN color rather than via AlphaData
% transparency: AlphaData does not survive exportgraphics's rasterization, which
% renders the transparent region BLACK and inverts how the panel reads. Setting
% the axes color paints NaN cells with the background instead.
if cfg.colors.blank_empty_bins
    set(ax, 'Color', 'w');
end

% Guard against an all-empty panel, where clim would get a NaN range.
finite_vals = c_display(isfinite(c_display));
if ~isempty(finite_vals) && min(finite_vals) < max(finite_vals)
    clim(ax, [min(finite_vals) max(finite_vals)]);
end

xlabel(ax, panel.xlabel, 'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, 'Color', cfg.colors.axis_labels);
ylabel(ax, panel.ylabel, 'FontSize', cfg.font.label_size, ...
    'FontName', cfg.font.family, 'Color', cfg.colors.axis_labels);

ax.FontSize = cfg.font.tick_size;
ax.FontName = cfg.font.family;
ax.LineWidth = cfg.plot.line_width;
ax.XColor = cfg.colors.axis_labels;
ax.YColor = cfg.colors.axis_labels;
box(ax, 'on');
if cfg.plot.show_grid
    grid(ax, 'on');
end

% Pin the axes to the binned span. imagesc leaves limits at the pixel CENTERS,
% which clips the outer half-bin on every side.
xlim(ax, [x_edges(1) x_edges(end)]);
ylim(ax, [y_edges(1) y_edges(end)]);

% Decade ticks, matching the 3-tick convention Figure 6 G/H/I force on both
% axes. Ticks outside this panel's binned range are dropped rather than drawn
% off the data.
apply_decade_ticks(ax, x_edges, y_edges, cfg.plot.tick_decades);

if cfg.plot.show_colorbar
    cb = colorbar(ax);
    cb.Label.String = cbar_label;
    cb.Label.FontSize = cfg.font.label_size;
    cb.Label.FontName = cfg.font.family;
    cb.FontSize = cfg.font.tick_size;
    cb.LineWidth = cfg.plot.line_width;
end

end


% ========================================================================
function apply_decade_ticks(ax, x_edges, y_edges, tick_decades)
% APPLY_DECADE_TICKS Label log10-space axes with 10^n decade ticks.
%
% Axis data is log10(beta), so a decade tick sits at the integer itself. Only
% decades inside the binned span are kept, so no tick floats off the data.

x_ticks = tick_decades(tick_decades >= x_edges(1) & tick_decades <= x_edges(end));
y_ticks = tick_decades(tick_decades >= y_edges(1) & tick_decades <= y_edges(end));

if ~isempty(x_ticks)
    ax.XTick = x_ticks;
    ax.XTickLabel = arrayfun(@(d) sprintf('10^{%d}', d), x_ticks, ...
        'UniformOutput', false);
end
if ~isempty(y_ticks)
    ax.YTick = y_ticks;
    ax.YTickLabel = arrayfun(@(d) sprintf('10^{%d}', d), y_ticks, ...
        'UniformOutput', false);
end

ax.XTickLabelRotation = 0;
ax.YTickLabelRotation = 0;

end


% ========================================================================
function cmap = white_to_color(color, n_levels)
% WHITE_TO_COLOR Colormap ramping white (sparsest) to `color` (densest).

cmap = [linspace(1, color(1), n_levels)', ...
        linspace(1, color(2), n_levels)', ...
        linspace(1, color(3), n_levels)'];

end


% ========================================================================
function fig4_path = resolve_fig4_path(fig4_path)
% RESOLVE_FIG3_PATH Make the default Figure 4 data path absolute.
%
% Mirrors plot_beta_distributions so the function works run from the repo root
% or from workflows/. A caller-supplied path is passed through untouched.

if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    % Anchored to this file's own location, not pwd: this is a function, so
    % pwd is the caller's directory. The old form walked up one level from
    % anything containing 'workflows', landing on workflows/ rather than the
    % root when called from workflows/utilities/.
    root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
end

end
