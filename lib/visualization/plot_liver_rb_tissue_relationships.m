function [fig_a, fig_b, fig_c, fig_d] = plot_liver_rb_tissue_relationships(results, varargin)
% PLOT_LIVER_RB_TISSUE_RELATIONSHIPS Generate Figure S1a-d scatter plots
%
% Creates four separate scatter plots showing relationships between T4 and T3
% phases and amplitudes in the Liver tissue (LT) and RB tissue. Points are colored by
% a continuous diverging colormap based on log10(beta_intra / beta_extra).
%
% Used for Figure S2 panels A-D.
%
% Syntax:
%   [fig_a, fig_b, fig_c, fig_d] = plot_liver_rb_tissue_relationships(results)
%   [...] = plot_liver_rb_tissue_relationships(results, 'Bounds', bounds)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds' - Bounds structure (default: config_filtering_bounds())
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'ParentAxes' - 4-element axes array [ax_a ax_b ax_c ax_d] to render the four
%                  scatter panels into (composite mode). When supplied, no new
%                  figures are created. Default [] (standalone: own figures).
%
% Outputs:
%   fig_a - Panel A: T4LT vs T4RBT phase (X=T4RBT, Y=T4LT)
%   fig_b - Panel B: T4LT vs T4RBT amplitude (X=T4RBT, Y=T4LT)
%   fig_c - Panel C: T3LT vs T3RBT phase (X=T3RBT, Y=T3LT)
%   fig_d - Panel D: T3LT vs T3RBT amplitude (X=T3RBT, Y=T3LT)
%
% Colors (continuous diverging colormap by beta ratio):
%   Magenta [0.80 0.15 0.45] - Extrathyroidal conversion dominant (ratio < 0)
%   Light Grey [0.90 0.90 0.90] - Balanced (ratio ~ 1)
%   Cerulean [0.10 0.65 0.85] - Intrathyroidal conversion dominant (ratio > 0)
%   Scale: log10(beta_intrathyroidal / beta_extrathyroidal)
%
% Example:
%   [fig_a, fig_b, fig_c, fig_d] = plot_liver_rb_tissue_relationships(results);
%
% See also: generate_figure_s2, plot_phase_relationship, config_filtering_bounds

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || (numel(x) == 4 && all(isgraphics(x, 'axes'))));
parse(p, results, varargin{:});

composite_mode = ~isempty(p.Results.ParentAxes);

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

fig_pos = p.Results.FigurePosition;

%% Load global visualization settings
global_cfg = config_pbk_analysis();

color_labels = global_cfg.visualization.colors.labels;  % Inherited from global (Black)

%% Font and marker settings (inherited from global config)
font_family = global_cfg.visualization.font.family;
font_size_labels = global_cfg.visualization.font.label_size;
font_size_ticks = global_cfg.visualization.font.tick_size;
line_width = global_cfg.visualization.line_width;
marker_size = global_cfg.visualization.markers.size_default;
marker_style = global_cfg.visualization.markers.style_scatter;

%% Extract data from results
if isfield(results, 'outputs') && isfield(results.outputs, 'phase_change')
    % Phase data
    fT3B_phase = results.outputs.phase_change.fT3B;
    fT4B_phase = results.outputs.phase_change.fT4B;
    T3RBT_phase = results.outputs.phase_change.T3RBT;
    T4RBT_phase = results.outputs.phase_change.T4RBT;
    T3LT_phase = results.outputs.phase_change.T3LT;
    T4LT_phase = results.outputs.phase_change.T4LT;

    % Magnitude data (percentage change)
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    T3RBT_pct = results.outputs.percentage_change.T3RBT;
    T4RBT_pct = results.outputs.percentage_change.T4RBT;
    T3LT_pct = results.outputs.percentage_change.T3LT;
    T4LT_pct = results.outputs.percentage_change.T4LT;

    % Calculate PAR for filtering
    PAR_blood = fT3B_pct ./ fT4B_pct;
else
    error('plot_liver_rb_tissue_relationships:InvalidFormat', ...
        'Results must be in structured format with outputs.phase_change fields');
end

%% Extract beta amplitudes for color categorization
if isfield(results, 'mc_params')
    beta_intrathyroidal = results.mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
    beta_extrathyroidal = results.mc_params.amplitudes.beta_T4_to_T3_RB_fold;
elseif isfield(results, 'inputs')
    beta_intrathyroidal = results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
    beta_extrathyroidal = results.inputs.amplitudes.beta_T4_to_T3_RB_fold;
else
    error('plot_liver_rb_tissue_relationships:NoBetaData', ...
        'Results must contain mc_params or inputs field with beta amplitudes');
end

%% Filter for physiologically valid points (same as Figure 6a/6a/7a)
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR_blood >= bounds.ratio_min & ...
               PAR_blood <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points for liver-RB tissue relationships: %d/%d (%.1f%%)\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_liver_rb_tissue_relationships:NoValidPoints', ...
        'No points within physiological bounds. Returning empty figures.');
    fig_a = []; fig_b = []; fig_c = []; fig_d = [];
    return;
end

%% Build diverging colormap and compute beta ratio
[cmap_diverging, beta_ratio, clim_val] = beta_ratio_colormap( ...
    beta_intrathyroidal, beta_extrathyroidal, valid_idx);

%% Panel A: T4LT vs T4RBT phase (X=T4RBT, Y=T4LT)
[fig_a, axA] = panel_axes(composite_mode, p.Results.ParentAxes, 1, fig_pos);
hold(axA, 'on');

scatter(axA, T4RBT_phase(valid_idx)/15, T4LT_phase(valid_idx)/15, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axA, cmap_diverging);
clim(axA, [-clim_val clim_val]);

hold(axA, 'off');

xlabel(axA, '{\itT4RBT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axA, '{\itT4LT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_phase(axA, font_family, font_size_ticks, line_width, color_labels);
box(axA, 'on'); grid(axA, 'on');
drawnow;

%% Percent scaling for the amplitude panels (B and D)
% percentage_change is a FRACTION despite its name -- run_bode_monte_carlo
% computes mag_A ./ steady_state_level and never multiplies by 100, so a
% stored 1.0 means the peak deviation equals the steady-state level, i.e. a
% 100% swing. Scaled here at PLOT time only, so the axes can honestly carry a
% (%) sign, as Figures 6C/F and 7C/F do for the same quantity.
%
% Deliberately NOT applied to the stored field: percentage_change is read by
% ~50 files (PAR, the filtering bounds, every other figure) and rescaling it
% would invalidate the cached .mat datasets. Display-only is the whole point.
PCT = 100;

%% Panel B: T4LT vs T4RBT amplitude (X=T4RBT, Y=T4LT)
[fig_b, axB] = panel_axes(composite_mode, p.Results.ParentAxes, 2, fig_pos);
hold(axB, 'on');

scatter(axB, T4RBT_pct(valid_idx) * PCT, T4LT_pct(valid_idx) * PCT, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axB, cmap_diverging);
clim(axB, [-clim_val clim_val]);
hold(axB, 'off');

xlabel(axB, '{\itT4RBT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axB, '{\itT4LT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_magnitude(axB, font_family, font_size_ticks, line_width, color_labels);
box(axB, 'on'); grid(axB, 'on');
drawnow;

%% Panel C: T3LT vs T3RBT phase (X=T3RBT, Y=T3LT)
[fig_c, axC] = panel_axes(composite_mode, p.Results.ParentAxes, 3, fig_pos);
hold(axC, 'on');

scatter(axC, T3RBT_phase(valid_idx)/15, T3LT_phase(valid_idx)/15, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axC, cmap_diverging);
clim(axC, [-clim_val clim_val]);
hold(axC, 'off');

xlabel(axC, '{\itT3RBT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axC, '{\itT3LT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_phase(axC, font_family, font_size_ticks, line_width, color_labels);
box(axC, 'on'); grid(axC, 'on');
drawnow;

%% Panel D: T3LT vs T3RBT amplitude (X=T3RBT, Y=T3LT)
[fig_d, axD] = panel_axes(composite_mode, p.Results.ParentAxes, 4, fig_pos);
hold(axD, 'on');

scatter(axD, T3RBT_pct(valid_idx) * PCT, T3LT_pct(valid_idx) * PCT, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axD, cmap_diverging);
clim(axD, [-clim_val clim_val]);
hold(axD, 'off');

xlabel(axD, '{\itT3RBT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axD, '{\itT3LT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_magnitude(axD, font_family, font_size_ticks, line_width, color_labels);
box(axD, 'on'); grid(axD, 'on');
drawnow;

fprintf('Liver-RB tissue relationships generated successfully\n');

end

%% Helper: resolve the target axes for a panel (composite vs standalone)
function [fig, ax] = panel_axes(composite_mode, parent_axes, idx, fig_pos)
% PANEL_AXES Return [fig, ax] either from a provided ParentAxes (composite) or
% a freshly created figure (standalone). idx selects the ParentAxes element.
if composite_mode
    ax = parent_axes(idx);
    fig = ancestor(ax, 'figure');
else
    fig = figure('Position', fig_pos);
    ax = gca;
end
end

%% Helper function to format phase plot axes
function format_axis_phase(ax, font_family, font_size_ticks, line_width, color_labels)
% FORMAT_AXIS_PHASE Apply consistent axis formatting for phase plots

ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Set axis limits and ticks (square [-12,12] box, ticks every 3 h)
xlim(ax, [-12, 12]);
ylim(ax, [-12, 12]);
ax.XTick = -12:3:12;
ax.YTick = -12:3:12;

end

%% Helper function to format magnitude plot axes
function format_axis_magnitude(ax, font_family, font_size_ticks, line_width, color_labels)
% FORMAT_AXIS_MAGNITUDE Apply consistent axis formatting for magnitude plots

ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Set log scale for magnitude plots
set(ax, 'XScale', 'log', 'YScale', 'log');
ax.XMinorGrid = 'off';
ax.YMinorGrid = 'off';

% Apply axis tight for proper rendering
axis(ax, 'tight');

% Label a decade tick on every power of 10 across the data span (matches Fig 7/7).
set_decade_ticks(ax);

end

%% Helper: place a labeled tick at every power of 10 spanning the axis limits
function set_decade_ticks(ax)
xl = xlim(ax);
yl = ylim(ax);
xt = 10 .^ (floor(log10(xl(1))) : ceil(log10(xl(2))));
yt = 10 .^ (floor(log10(yl(1))) : ceil(log10(yl(2))));
ax.XTick = xt;
ax.YTick = yt;
end
