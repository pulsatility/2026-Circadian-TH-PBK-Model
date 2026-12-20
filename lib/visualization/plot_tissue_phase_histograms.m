function [fig_T4RBT, fig_T3RBT] = plot_tissue_phase_histograms(results, varargin)
% PLOT_TISSUE_PHASE_HISTOGRAMS Generate histograms of T4RBT and T3RBT phases
%
% Creates two separate histogram figures for physiologically valid points
% (from Figure 6a valid points):
% - T4RBT (RB tissue T4) phase distribution (Royal Blue - matches Figure 6a)
% - T3RBT (RB tissue T3) phase distribution (Vermilion - matches Figure 6a)
%
% Used for Figure 7a panels.
%
% Syntax:
%   [fig_T4RBT, fig_T3RBT] = plot_tissue_phase_histograms(results)
%   [fig_T4RBT, fig_T3RBT] = plot_tissue_phase_histograms(results, 'Bounds', bounds)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds' - Bounds structure (default: config_filtering_bounds())
%   'NumBins' - Number of histogram bins (default: 24)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'ParentAxes' - 2-element axes array [ax_T4RBT ax_T3RBT] to render the two
%                  histograms into (composite mode). When supplied, no new
%                  figures are created and the config fonts are used. Default []
%                  (standalone: each histogram gets its own figure).
%
% Outputs:
%   fig_T4RBT - Figure handle (standalone) or parent figure (composite) for T4RBT
%   fig_T3RBT - Figure handle (standalone) or parent figure (composite) for T3RBT
%
% Example:
%   [fig_T4RBT, fig_T3RBT] = plot_tissue_phase_histograms(results);
%
% See also: generate_figure_7, plot_phase_histograms, config_filtering_bounds

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'NumBins', 24, @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || (numel(x) == 2 && all(isgraphics(x, 'axes'))));
parse(p, results, varargin{:});

composite_mode = ~isempty(p.Results.ParentAxes);

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

num_bins = p.Results.NumBins;
fig_pos = p.Results.FigurePosition;

%% Define colors (matching Figure 6a valid points)
color_T4RBT = [0.00 0.27 0.60];     % Royal Blue (T4 - matches Figure 6a)
color_T3RBT = [0.85 0.33 0.10];     % Vermilion (T3 - matches Figure 6a)
color_labels = [0.15 0.15 0.15];    % Dark Charcoal (axis/tick labels)

%% Font settings (composite: inherit global config; standalone: legacy 24 pt)
if composite_mode
    global_cfg = config_pbk_analysis();
    font_family = global_cfg.visualization.font.family;
    font_size_labels = global_cfg.visualization.font.label_size;
    font_size_ticks = global_cfg.visualization.font.tick_size;
    line_width = global_cfg.visualization.line_width;
else
    font_family = 'Helvetica';
    font_size_labels = 24;
    font_size_ticks = 24;
    line_width = 2;
end

%% Extract data from results
% Handle both new structured format and legacy format
if isfield(results, 'outputs') && isfield(results.outputs, 'phase_change')
    % New structured format
    fT3B_phase = results.outputs.phase_change.fT3B;
    fT4B_phase = results.outputs.phase_change.fT4B;
    T3RBT_phase = results.outputs.phase_change.T3RBT;
    T4RBT_phase = results.outputs.phase_change.T4RBT;
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    PAR = fT3B_pct ./ fT4B_pct;
else
    error('plot_tissue_phase_histograms:InvalidFormat', ...
        'Results must be in structured format with outputs.phase_change fields');
end

%% Filter for physiologically valid points (same as Figure 6a valid points)
% Must satisfy BOTH phase and ratio bounds
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR >= bounds.ratio_min & ...
               PAR <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points for tissue histograms: %d/%d (%.1f%%)\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_tissue_phase_histograms:NoValidPoints', ...
        'No points within physiological bounds. Returning empty figures.');
    fig_T4RBT = [];
    fig_T3RBT = [];
    return;
end

%% Extract valid data
T4RBT_phase_valid = T4RBT_phase(valid_idx);
T3RBT_phase_valid = T3RBT_phase(valid_idx);

%% Convert phase to hours (degrees / 15)
T4RBT_phase_hours = T4RBT_phase_valid / 15;
T3RBT_phase_hours = T3RBT_phase_valid / 15;

%% Create T4RBT Phase Histogram
if composite_mode
    ax = p.Results.ParentAxes(1);
    fig_T4RBT = ancestor(ax, 'figure');
else
    fig_T4RBT = figure('Position', fig_pos);
    ax = gca;
end

histogram(ax, T4RBT_phase_hours, num_bins, 'FaceColor', color_T4RBT, ...
    'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);

xlabel(ax, '{\itT4RBT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(ax, 'Count', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Hide y-axis 0 label
yticks_current = ax.YTick;
ytick_labels = arrayfun(@(x) num2str(x), yticks_current, 'UniformOutput', false);
ytick_labels(yticks_current == 0) = {''};
ax.YTick = yticks_current;         % Lock tick positions
ax.YTickMode = 'manual';           % Prevent tick position auto-update
ax.YTickLabel = ytick_labels;      % Set custom labels
ax.YTickLabelMode = 'manual';      % Prevent label auto-update

% Composite mode: add a little headroom so the top bar/tick clears the frame,
% and pin the phase x-axis to [-12, 12] with ticks every 3 h.
if composite_mode
    ax.YLim = [ax.YLim(1), max(yticks_current) * 1.06];
    xlim(ax, [-12, 12]);
    ax.XTick = -12:3:12;
end

box(ax, 'on');
grid(ax, 'off');

%% Create T3RBT Phase Histogram
if composite_mode
    ax = p.Results.ParentAxes(2);
    fig_T3RBT = ancestor(ax, 'figure');
else
    fig_T3RBT = figure('Position', fig_pos);
    ax = gca;
end

histogram(ax, T3RBT_phase_hours, num_bins, 'FaceColor', color_T3RBT, ...
    'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);

xlabel(ax, '{\itT3RBT} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel(ax, 'Count', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Hide y-axis 0 label
yticks_current = ax.YTick;
ytick_labels = arrayfun(@(x) num2str(x), yticks_current, 'UniformOutput', false);
ytick_labels(yticks_current == 0) = {''};
ax.YTick = yticks_current;         % Lock tick positions
ax.YTickMode = 'manual';           % Prevent tick position auto-update
ax.YTickLabel = ytick_labels;      % Set custom labels
ax.YTickLabelMode = 'manual';      % Prevent label auto-update

% Composite mode: add a little headroom so the top bar/tick clears the frame,
% and pin the phase x-axis to [-12, 12] with ticks every 3 h.
if composite_mode
    ax.YLim = [ax.YLim(1), max(yticks_current) * 1.06];
    xlim(ax, [-12, 12]);
    ax.XTick = -12:3:12;
end

box(ax, 'on');
grid(ax, 'off');

fprintf('Tissue phase histograms generated successfully\n');

end
