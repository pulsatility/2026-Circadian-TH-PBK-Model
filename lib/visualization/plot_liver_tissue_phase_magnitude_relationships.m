function [fig_b, fig_c, fig_e, fig_f] = plot_liver_tissue_phase_magnitude_relationships(results, varargin)
% PLOT_LIVER_TISSUE_PHASE_MAGNITUDE_RELATIONSHIPS Generate Figure 8 b,c,e,f scatter plots
%
% Creates four separate scatter plots showing relationships between T4LT and T3LT
% phases and magnitudes in the Liver tissue and body blood. Points are colored by
% a continuous diverging colormap based on log10(beta_intra / beta_extra).
%
% Used for Figure 8 panels B, C, E, F.
%
% Syntax:
%   [fig_b, fig_c, fig_e, fig_f] = plot_liver_tissue_phase_magnitude_relationships(results)
%   [...] = plot_liver_tissue_phase_magnitude_relationships(results, 'Bounds', bounds)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds' - Bounds structure (default: config_filtering_bounds())
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'ParentAxes' - 4-element axes array [ax_b ax_c ax_e ax_f] to render the four
%                  scatter panels into (composite mode). When supplied, no new
%                  figures are created and config fonts/markers are used.
%                  Default [] (standalone: each panel gets its own figure).
%
% Outputs:
%   fig_b - Panel B: T4LT vs fT4B phase
%   fig_c - Panel C: T4LT vs fT4B amplitude (log-log)
%   fig_e - Panel E: T3LT vs fT3B phase (restricted X)
%   fig_f - Panel F: T3LT vs fT3B amplitude (log-log)
%
% Colors (continuous diverging colormap by beta ratio):
%   Magenta [0.80 0.15 0.45] - Extrathyroidal conversion dominant (ratio < 0)
%   Light Grey [0.90 0.90 0.90] - Balanced (ratio ~ 1)
%   Cerulean [0.10 0.65 0.85] - Intrathyroidal conversion dominant (ratio > 0)
%   Scale: log10(beta_intrathyroidal / beta_extrathyroidal)
%
% Example:
%   [fig_b, fig_c, fig_e, fig_f] = plot_liver_tissue_phase_magnitude_relationships(results);
%
% See also: generate_figure_8, plot_phase_relationship, config_filtering_bounds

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

color_labels = [0.15 0.15 0.15];   % Dark Charcoal (axis/tick labels)

%% Font and marker settings (composite: global config; standalone: legacy 24 pt)
if composite_mode
    global_cfg = config_pbk_analysis();
    font_family = global_cfg.visualization.font.family;
    font_size_labels = global_cfg.visualization.font.label_size;
    font_size_ticks = global_cfg.visualization.font.tick_size;
    line_width = global_cfg.visualization.line_width;
    marker_size = global_cfg.visualization.markers.size_default;
    marker_style = global_cfg.visualization.markers.style_scatter;
else
    font_family = 'Helvetica';
    font_size_labels = 24;
    font_size_ticks = 24;
    line_width = 2;
    marker_size = 36;
    marker_style = '.';
end

%% Extract data from results
if isfield(results, 'outputs') && isfield(results.outputs, 'phase_change')
    % Phase data
    fT3B_phase = results.outputs.phase_change.fT3B;
    fT4B_phase = results.outputs.phase_change.fT4B;
    T3LT_phase = results.outputs.phase_change.T3LT;
    T4LT_phase = results.outputs.phase_change.T4LT;

    % Magnitude data (percentage change)
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    T3LT_pct = results.outputs.percentage_change.T3LT;
    T4LT_pct = results.outputs.percentage_change.T4LT;

    % Calculate PAR for filtering
    PAR_blood = fT3B_pct ./ fT4B_pct;
else
    error('plot_liver_tissue_phase_magnitude_relationships:InvalidFormat', ...
        'Results must be in structured format with outputs.phase_change fields');
end

%% Extract beta amplitudes for color categorization
if isfield(results, 'mc_params')
    beta_intrathyroidal = results.mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
    beta_extrathyroidal = results.mc_params.amplitudes.beta_T4_to_T3_liver_fold;
elseif isfield(results, 'inputs')
    beta_intrathyroidal = results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
    beta_extrathyroidal = results.inputs.amplitudes.beta_T4_to_T3_liver_fold;
else
    error('plot_liver_tissue_phase_magnitude_relationships:NoBetaData', ...
        'Results must contain mc_params or inputs field with beta amplitudes');
end

%% Filter for physiologically valid points (same as Figure 6a/7a)
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR_blood >= bounds.ratio_min & ...
               PAR_blood <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points for liver tissue relationships: %d/%d (%.1f%%)\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_liver_tissue_phase_magnitude_relationships:NoValidPoints', ...
        'No points within physiological bounds. Returning empty figures.');
    fig_b = []; fig_c = []; fig_e = []; fig_f = [];
    return;
end

%% Build diverging colormap and compute beta ratio
[cmap_diverging, beta_ratio, clim_val] = beta_ratio_colormap( ...
    beta_intrathyroidal, beta_extrathyroidal, valid_idx);

%% Panel B: T4LT vs fT4B phase (X = fT4B, Y = T4LT)
[fig_b, axB] = panel_axes(composite_mode, p.Results.ParentAxes, 1, fig_pos);
hold(axB, 'on');

scatter(axB, fT4B_phase(valid_idx)/15, T4LT_phase(valid_idx)/15, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axB, cmap_diverging);
clim(axB, [-clim_val clim_val]);

hold(axB, 'off');

xlabel(axB, '{\itfT4} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axB, '{\itT4LT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_phase(axB, font_family, font_size_ticks, line_width, color_labels);
box(axB, 'on'); grid(axB, 'on');
drawnow;

%% Percent scaling for the amplitude panels (C and F)
% percentage_change is a FRACTION despite its name -- run_bode_monte_carlo
% computes mag_A ./ steady_state_level and never multiplies by 100, so a
% stored 1.0 means the peak deviation equals the steady-state level, i.e. a
% 100% swing. Scaled here at PLOT time only, so the axes can honestly carry a
% (%) sign, exactly as plot_bode_frequency_response_logmag does for Figure 10.
%
% Deliberately NOT applied to the stored field: percentage_change is read by
% ~50 files (PAR, the filtering bounds, every other figure) and rescaling it
% would invalidate the cached .mat datasets. Display-only is the whole point.
PCT = 100;

%% Panel C: T4LT vs fT4B amplitude (X = fT4B, Y = T4LT)
[fig_c, axC] = panel_axes(composite_mode, p.Results.ParentAxes, 2, fig_pos);
hold(axC, 'on');

scatter(axC, fT4B_pct(valid_idx) * PCT, T4LT_pct(valid_idx) * PCT, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axC, cmap_diverging);
clim(axC, [-clim_val clim_val]);
hold(axC, 'off');

xlabel(axC, '{\itfT4} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axC, '{\itT4LT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_magnitude(axC, font_family, font_size_ticks, line_width, color_labels);
box(axC, 'on'); grid(axC, 'on');
drawnow;

%% Panel E: T3LT vs fT3B phase (X = fT3B, Y = T3LT) - restricted X-axis
[fig_e, axE] = panel_axes(composite_mode, p.Results.ParentAxes, 3, fig_pos);
hold(axE, 'on');

scatter(axE, fT3B_phase(valid_idx)/15, T3LT_phase(valid_idx)/15, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axE, cmap_diverging);
clim(axE, [-clim_val clim_val]);
hold(axE, 'off');

xlabel(axE, '{\itfT3} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axE, '{\itT3LT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_phase_restricted(axE, font_family, font_size_ticks, line_width, color_labels);
box(axE, 'on'); grid(axE, 'on');
drawnow;

%% Panel F: T3LT vs fT3B amplitude (X = fT3B, Y = T3LT)
[fig_f, axF] = panel_axes(composite_mode, p.Results.ParentAxes, 4, fig_pos);
hold(axF, 'on');

scatter(axF, fT3B_pct(valid_idx) * PCT, T3LT_pct(valid_idx) * PCT, ...
    marker_size, beta_ratio(valid_idx), marker_style);
colormap(axF, cmap_diverging);
clim(axF, [-clim_val clim_val]);
hold(axF, 'off');

xlabel(axF, '{\itfT3} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(axF, '{\itT3LT} amplitude (%)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

format_axis_magnitude(axF, font_family, font_size_ticks, line_width, color_labels);
box(axF, 'on'); grid(axF, 'on');
drawnow;

fprintf('Liver tissue phase-magnitude relationships generated successfully\n');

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
ax.XTickLabelRotation = 30;   % diagonal x-labels so the 0 doesn't collide at the origin

end

%% Helper function to format phase plot axes with restricted X-axis (Panel E only)
function format_axis_phase_restricted(ax, font_family, font_size_ticks, line_width, color_labels)
% FORMAT_AXIS_PHASE_RESTRICTED Apply axis formatting with restricted X range for fT3B

ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Set axis limits - X restricted to fT3B range (-3 to 0h), Y = [-12,12]
xlim(ax, [-3, 0]);
ylim(ax, [-12, 12]);
ax.XTick = -3:0.5:0;  % 0.5h intervals for restricted range
ax.YTick = -12:3:12;  % Standard 3h intervals
ax.XTickLabelRotation = 30;   % diagonal x-labels so the 0 doesn't collide at the origin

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

% Label a decade tick on every power of 10 across the data span, so the
% log axes show more than the ~3 labels MATLAB picks by default.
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
