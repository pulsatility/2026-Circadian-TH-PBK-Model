function [fig1, fig2, fig4] = plot_beta_distributions(results, varargin)
% PLOT_BETA_DISTRIBUTIONS Generate beta amplitude 2D scatter plots
%
% Creates three separate figures showing pairwise 2D comparisons of the three
% beta amplitudes (de novo, intrathyroidal, extrathyroidal) for physiologically
% valid points. Points are colored by whether their resulting T4 phase falls
% within or outside the T4 phase range from Figure 4 valid points.
%
% Syntax:
%   [fig1, fig2, fig4] = plot_beta_distributions(results)
%   [...] = plot_beta_distributions(results, 'Bounds', bounds)
%   [...] = plot_beta_distributions(..., 'Fig4DataPath', path)
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds' - Bounds structure (default: config_filtering_bounds())
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'Fig4DataPath' - Path to Figure 4 data file (default: 'data/paper/figure_4_simulation.mat')
%
% Outputs:
%   fig1 - 2D: X = Intrathyroidal, Y = Extrathyroidal (Figure 6g)
%   fig2 - 2D: X = De novo, Y = Intrathyroidal (Figure 6h)
%   fig4 - 2D: X = De novo, Y = Extrathyroidal (Figure 6i)
%
% Colors (all plots - cross-scenario comparison):
%   Royal Blue [0.00 0.27 0.60]: T4 phase within Figure 4 T4 phase range
%   Forest Green [0.13 0.55 0.13]: T4 phase outside Figure 4 T4 phase range
%   (Note: This is not a validity indicator, but a comparison to Figure 4 baseline)
%
% Example:
%   [fig1, fig2, fig4] = plot_beta_distributions(results);
%
% See also: plot_parameter_distribution_2d

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
% ParentAxes: 3-element axes array [ax1 ax2 ax3] to render panels G,H,I into
% existing tiles (for composite figures). Empty => create standalone figures.
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || (numel(x) == 3 && all(isgraphics(x, 'axes'))));
parse(p, results, varargin{:});

% Composite mode: render the three panels into provided tiles.
composite_mode = ~isempty(p.Results.ParentAxes);

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

fig_pos = p.Results.FigurePosition;
fig4_path = p.Results.Fig4DataPath;

% Construct absolute path to Figure 4 data if using default relative path
if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    % Anchored to this file's own location, not pwd: this is a function, so
    % pwd is the caller's directory. The old form walked up one level from
    % anything containing 'workflows', landing on workflows/ rather than the
    % root when called from workflows/utilities/.
    root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
end

%% Load global visualization settings
global_cfg = config_pbk_analysis();

%% Define colors and styling (matching the former plot_alpha_comparisons)
color_within_fig4 = [0.00 0.27 0.60];  % Royal Blue (within Figure 4 T4 range)
color_outside_fig4 = [0.13 0.55 0.13]; % Forest Green (outside Figure 4 T4 range)
color_labels = global_cfg.visualization.colors.labels;  % Inherited from global (Black)

% Font and marker settings (inherited from global config)
font_family = global_cfg.visualization.font.family;
font_size_labels = global_cfg.visualization.font.label_size;
font_size_ticks = global_cfg.visualization.font.tick_size;
line_width = global_cfg.visualization.line_width;
marker_size = global_cfg.visualization.markers.size_default;
marker_style = global_cfg.visualization.markers.style_scatter;

%% Select valid points and split them by the Figure 4 T4 phase range
% Shared with plot_beta_density so the scatter panels and their density
% counterpart can never drift apart in what they select or how they categorize.
% select_beta_groups errors on an empty selection; these panels have always
% degraded to empty figures with a warning instead, so that contract is kept.
try
    sel = select_beta_groups(results, bounds, fig4_path);
catch ME
    if strcmp(ME.identifier, 'select_beta_groups:NoValidPoints')
        warning('plot_beta_distributions:NoValidPoints', ...
            'No points within physiological bounds. Returning empty figures.');
        fig1 = []; fig2 = []; fig4 = [];
        return;
    end
    rethrow(ME);
end

beta_de_novo_valid = sel.beta_de_novo;
beta_intrathyroidal_valid = sel.beta_intrathyroidal;
beta_extrathyroidal_valid = sel.beta_extrathyroidal;
within_fig4_range = sel.within_fig4;
outside_fig4_range = sel.outside_fig4;


%% Figure 1 (5g): 2D plot - Intrathyroidal vs Extrathyroidal
if composite_mode
    ax = p.Results.ParentAxes(1);
    fig1 = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so bare scatter() lands in it
else
    fig1 = figure('Position', fig_pos);
end

% Plot outside Figure 4 range (Forest Green) first
if sum(outside_fig4_range) > 0
    scatter(beta_intrathyroidal_valid(outside_fig4_range), ...
        beta_extrathyroidal_valid(outside_fig4_range), ...
        marker_size, color_outside_fig4, marker_style);
end
hold on;

% Plot within Figure 4 range (Royal Blue) on top
if sum(within_fig4_range) > 0
    scatter(beta_intrathyroidal_valid(within_fig4_range), ...
        beta_extrathyroidal_valid(within_fig4_range), ...
        marker_size, color_within_fig4, marker_style);
end
hold off;

xlabel('\beta (IC)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel('\beta (EC)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;
set(ax, 'XScale', 'log', 'YScale', 'log');
ax.XMinorGrid = 'off';
ax.YMinorGrid = 'off';
axis tight;
box on;
grid on;
drawnow;

%% Figure 2 (5h): 2D plot - De novo vs Intrathyroidal
if composite_mode
    ax = p.Results.ParentAxes(2);
    fig2 = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES>
else
    fig2 = figure('Position', fig_pos);
end

% Plot outside Figure 4 range (Forest Green) first
if sum(outside_fig4_range) > 0
    scatter(beta_de_novo_valid(outside_fig4_range), ...
        beta_intrathyroidal_valid(outside_fig4_range), ...
        marker_size, color_outside_fig4, marker_style);
end
hold on;

% Plot within Figure 4 range (Royal Blue) on top
if sum(within_fig4_range) > 0
    scatter(beta_de_novo_valid(within_fig4_range), ...
        beta_intrathyroidal_valid(within_fig4_range), ...
        marker_size, color_within_fig4, marker_style);
end
hold off;

xlabel('\beta (DNS)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel('\beta (IC)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;
set(ax, 'XScale', 'log', 'YScale', 'log');
ax.XMinorGrid = 'off';
ax.YMinorGrid = 'off';
axis tight;
box on;
grid on;
drawnow;

%% Figure 4 (5i): 2D plot - De novo vs Extrathyroidal
if composite_mode
    ax = p.Results.ParentAxes(3);
    fig4 = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES>
else
    fig4 = figure('Position', fig_pos);
end

% Plot outside Figure 4 range (Forest Green) first
if sum(outside_fig4_range) > 0
    scatter(beta_de_novo_valid(outside_fig4_range), ...
        beta_extrathyroidal_valid(outside_fig4_range), ...
        marker_size, color_outside_fig4, marker_style);
end
hold on;

% Plot within Figure 4 range (Royal Blue) on top
if sum(within_fig4_range) > 0
    scatter(beta_de_novo_valid(within_fig4_range), ...
        beta_extrathyroidal_valid(within_fig4_range), ...
        marker_size, color_within_fig4, marker_style);
end
hold off;

xlabel('\beta (DNS)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);
ylabel('\beta (EC)', 'FontSize', font_size_labels, ...
    'FontName', font_family, 'Color', color_labels);

ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;
set(ax, 'XScale', 'log', 'YScale', 'log');
ax.XMinorGrid = 'off';
ax.YMinorGrid = 'off';
axis tight;
box on;
grid on;
drawnow;

fprintf('Three beta distribution figures generated successfully\n');

end
