function [fig_T3, fig_T4, fig_PAR] = plot_phase_histograms(results, varargin)
% PLOT_PHASE_HISTOGRAMS Generate histograms of T3 phase, T4 phase, and PAR
%
% Creates three separate histogram figures for physiologically valid points:
% - T3 (fT3B) phase distribution (Vermilion - matches Figure 4c)
% - T4 (fT4B) phase distribution (Royal Blue - matches Figure 4c)
% - PAR (Phase Amplitude Ratio) distribution (Teal for >1, Purple for <=1)
%
% Used for Figure 5b panels.
%
% Syntax:
%   [fig_T3, fig_T4, fig_PAR] = plot_phase_histograms(results)
%   [fig_T3, fig_T4, fig_PAR] = plot_phase_histograms(results, 'Bounds', bounds)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds' - Bounds structure (default: config_filtering_bounds())
%   'NumBins' - Number of histogram bins (default: 50)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 600 400])
%   'Fig4ColorCoding' - Use Figure 4 T4 range for coloring T4 histogram (default: false)
%   'Fig4DataPath'  - Path to Figure 4 data (default: 'data/paper/figure_4_simulation.mat')
%
% Outputs:
%   fig_T3 - Figure handle for T3 phase histogram
%   fig_T4 - Figure handle for T4 phase histogram
%   fig_PAR - Figure handle for PAR histogram
%
% Example:
%   [fig_T3, fig_T4, fig_PAR] = plot_phase_histograms(results);
%
% See also: generate_figure_5, config_filtering_bounds

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'NumBins', 26, @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);  % Match Figure 4 2D plots
addParameter(p, 'Fig4ColorCoding', false, @islogical);
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render the T4 panel into existing axes (for composite figures)
parse(p, results, varargin{:});

% Composite mode: render only the T4 panel into the provided axes.
composite_mode = ~isempty(p.Results.ParentAxes);

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

num_bins = p.Results.NumBins;
fig_pos = p.Results.FigurePosition;

%% Define colors (matching Figure 4c and 3d/3f)
color_T3 = [0.85 0.33 0.10];       % Vermilion (T3 - matches Figure 4c)
color_T4 = [0.00 0.27 0.60];       % Royal Blue (T4 - matches Figure 4c, default)
color_T4_within_fig4 = [0.00 0.27 0.60];  % Royal Blue (within Figure 4 T4 range)
color_T4_outside_fig4 = [0.13 0.55 0.13]; % Forest Green (outside Figure 4 T4 range)
color_PAR_high = [0.10 0.60 0.45]; % Teal (PAR > 1 - matches Figure 4d/3f)
color_PAR_low = [0.50 0.20 0.60];  % Royal Purple (PAR <= 1 - matches Figure 4d/3f)
color_labels = [0.15 0.15 0.15];   % Dark Charcoal (axis/tick labels)

%% Font settings (inherit from global config so composite panels match Figure 4)
global_cfg = config_pbk_analysis();
font_family = global_cfg.visualization.font.family;
font_size_labels = global_cfg.visualization.font.label_size;
font_size_ticks = global_cfg.visualization.font.tick_size;
line_width = global_cfg.visualization.line_width;

%% Extract data from results
% Handle both new structured format and legacy format
if isfield(results, 'outputs') && isfield(results.outputs, 'phase_change')
    % New structured format
    fT3B_phase = results.outputs.phase_change.fT3B;
    fT4B_phase = results.outputs.phase_change.fT4B;
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    PAR = fT3B_pct ./ fT4B_pct;
else
    error('plot_phase_histograms:InvalidFormat', ...
        'Results must be in structured format with outputs.phase_change fields');
end

%% Filter for physiologically valid points
% Must satisfy BOTH phase and ratio bounds
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);
ratio_valid = (PAR >= bounds.ratio_min & ...
               PAR <= bounds.ratio_max);
valid_idx = phase_valid & ratio_valid;

fprintf('Valid points for histograms: %d/%d (%.1f%%)\n', ...
    sum(valid_idx), length(valid_idx), 100*sum(valid_idx)/length(valid_idx));

%% Handle case with no valid points
if sum(valid_idx) == 0
    warning('plot_phase_histograms:NoValidPoints', ...
        'No points within physiological bounds. Returning empty figures.');
    fig_T3 = [];
    fig_T4 = [];
    fig_PAR = [];
    return;
end

%% Extract valid data
fT3B_phase_valid = fT3B_phase(valid_idx);
fT4B_phase_valid = fT4B_phase(valid_idx);
PAR_valid = PAR(valid_idx);

%% Load Figure 4 T4 range if Fig4ColorCoding enabled
if p.Results.Fig4ColorCoding
    [fig4_T4_min, fig4_T4_max] = load_figure4_t4_range(p.Results.Fig4DataPath, bounds);

    % Categorize T4 valid points by Figure 4 range
    T4_within_fig4 = (fT4B_phase_valid >= fig4_T4_min & fT4B_phase_valid <= fig4_T4_max);
    T4_outside_fig4 = ~T4_within_fig4;

    fprintf('T4 histogram: %d within Fig 4 range, %d outside\n', ...
        sum(T4_within_fig4), sum(T4_outside_fig4));
end

%% Convert phase to hours (degrees / 15)
fT3B_phase_hours = fT3B_phase_valid / 15;
fT4B_phase_hours = fT4B_phase_valid / 15;

%% Create T3 Phase Histogram (skipped in composite mode -- only T4 is used there)
if composite_mode
    fig_T3 = [];
else
    fig_T3 = figure('Position', fig_pos);

    histogram(fT3B_phase_hours, num_bins, 'FaceColor', color_T3, ...
        'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);

    xlabel('{\itfT3} phase (h)', 'FontSize', font_size_labels, ...
        'FontName', font_family, 'Color', color_labels);
    ylabel('Count', 'FontSize', font_size_labels, ...
        'FontName', font_family, 'Color', color_labels);

    ax = gca;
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

    box on;
    grid off;
end

%% Create T4 Phase Histogram (renders into ParentAxes in composite mode)
if composite_mode
    ax = p.Results.ParentAxes;
    fig_T4 = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so bare histogram() lands in it
else
    fig_T4 = figure('Position', fig_pos);
end

if p.Results.Fig4ColorCoding
    % Split T4 data by Figure 4 range
    fT4B_within_hours = fT4B_phase_hours(T4_within_fig4);
    fT4B_outside_hours = fT4B_phase_hours(T4_outside_fig4);

    % Compute common bin edges for consistent comparison
    bin_edges = linspace(-13, 13, num_bins + 1);

    % Plot outside Figure 4 range (Forest Green) first
    if ~isempty(fT4B_outside_hours)
        histogram(fT4B_outside_hours, bin_edges, 'FaceColor', color_T4_outside_fig4, ...
            'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 0.6);
    end
    hold on;

    % Plot within Figure 4 range (Royal Blue) on top
    if ~isempty(fT4B_within_hours)
        histogram(fT4B_within_hours, bin_edges, 'FaceColor', color_T4_within_fig4, ...
            'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 0.6);
    end
    hold off;
else
    % Default: single color histogram
    histogram(fT4B_phase_hours, num_bins, 'FaceColor', color_T4, ...
        'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);
end

xlabel('{\itfT4} phase (h)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel('Count', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;
xlim([-12, 12]);
ax.XTick = -12:3:12;

% Hide y-axis 0 label
yticks_current = ax.YTick;
ytick_labels = arrayfun(@(x) num2str(x), yticks_current, 'UniformOutput', false);
ytick_labels(yticks_current == 0) = {''};
ax.YTick = yticks_current;         % Lock tick positions
ax.YTickMode = 'manual';           % Prevent tick position auto-update
ax.YTickLabel = ytick_labels;      % Set custom labels
ax.YTickLabelMode = 'manual';      % Prevent label auto-update

box on;
grid off;

%% Create PAR Histogram (skipped in composite mode -- only T4 is used there)
if composite_mode
    fig_PAR = [];
    fprintf('T4 phase histogram (composite) generated successfully\n');
    return;
end

fig_PAR = figure('Position', fig_pos);

% Split PAR data by threshold
PAR_high = PAR_valid(PAR_valid > 1);
PAR_low = PAR_valid(PAR_valid <= 1);

% Compute common bin edges for consistent comparison
all_log_PAR = log10(PAR_valid);
bin_edges = linspace(min(all_log_PAR), max(all_log_PAR), num_bins + 1);

% Plot PAR <= 1 (Purple) first
if ~isempty(PAR_low)
    histogram(log10(PAR_low), bin_edges, 'FaceColor', color_PAR_low, ...
        'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);
end
hold on;

% Plot PAR > 1 (Teal) on top
if ~isempty(PAR_high)
    histogram(log10(PAR_high), bin_edges, 'FaceColor', color_PAR_high, ...
        'EdgeColor', color_labels, 'LineWidth', line_width, 'FaceAlpha', 1.0);
end
hold off;

xlabel('log_{10}(PAR)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel('Count', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Customize x-axis ticks to show actual PAR values
xlims = xlim;  % Get current x-axis limits
% Create ticks approximately every 0.2 log units
tick_spacing = 0.2;
xtick_values = floor(xlims(1)/tick_spacing)*tick_spacing : tick_spacing : ceil(xlims(2)/tick_spacing)*tick_spacing;
ax.XTick = xtick_values;
% Format labels to show actual PAR values (10^x) with 2 decimal places
ax.XTickLabel = arrayfun(@(x) sprintf('%.2f', 10^x), xtick_values, 'UniformOutput', false);

% Hide y-axis 0 label
yticks_current = ax.YTick;
ytick_labels = arrayfun(@(x) num2str(x), yticks_current, 'UniformOutput', false);
ytick_labels(yticks_current == 0) = {''};
ax.YTick = yticks_current;         % Lock tick positions
ax.YTickMode = 'manual';           % Prevent tick position auto-update
ax.YTickLabel = ytick_labels;      % Set custom labels
ax.YTickLabelMode = 'manual';      % Prevent label auto-update

box on;
grid off;

fprintf('Histograms generated successfully\n');
fprintf('  PAR > 1: %d points (Teal)\n', length(PAR_high));
fprintf('  PAR <= 1: %d points (Purple)\n', length(PAR_low));

end
