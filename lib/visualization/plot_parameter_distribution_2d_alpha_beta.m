function fig = plot_parameter_distribution_2d_alpha_beta(results, varargin)
% PLOT_PARAMETER_DISTRIBUTION_2D_ALPHA_BETA Plot phase vs T4 de novo amplitude
%
% Shows the relationship between phase (alpha) and the single swept amplitude
% beta (T4 de novo synthesis) for physiologically valid outputs.
%
% This is the simplified-Figure-3 counterpart of the paired panels E/F. In the
% 'figure3' scenario intrathyroidal conversion is switched off, so the
% beta-ratio panel (E) would divide by zero and the beta-vs-beta panel (F)
% would collapse onto a line. With one beta and one phase remaining, the whole
% sampled parameter space is this single alpha-vs-beta plane.
%
% Syntax:
%   fig = plot_parameter_distribution_2d_alpha_beta(results)
%   fig = plot_parameter_distribution_2d_alpha_beta(results, 'Bounds', bounds)
%   fig = plot_parameter_distribution_2d_alpha_beta(..., 'Title', 'My Plot')
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds'  - Bounds structure (default: config_filtering_bounds())
%   'Title'   - Plot title (default: '')
%   'SaveAs'  - Filename to save (.fig) (default: '', no save)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%
% Outputs:
%   fig - Figure handle
%
% Colors:
%   Goldenrod [0.85 0.65 0.10]: PAR valid (physiological)
%   Cool Grey [0.50 0.50 0.50]: PAR invalid (non-physiological)
%
% Example:
%   % Figure 3 panel E: phase vs T4 de novo amplitude
%   fig = plot_parameter_distribution_2d_alpha_beta(results, ...
%       'SaveAs', 'outputs/Figure_3_E_alpha_beta.fig');
%
% See also: plot_parameter_distribution_2d_ratio, plot_parameter_distribution_2d

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render into existing axes (for composite figures)
parse(p, results, varargin{:});

% Get bounds
if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

fig_pos = p.Results.FigurePosition;

%% Styling parameters (inherit print-size fonts/line/markers from global config)
global_cfg = config_pbk_analysis();
font_size_labels = global_cfg.visualization.font.label_size;
font_size_ticks = global_cfg.visualization.font.tick_size;
font_family = global_cfg.visualization.font.family;
marker_size_valid = global_cfg.visualization.markers.size_default;   % Goldenrod (larger)
marker_size_invalid = global_cfg.visualization.markers.size_small;   % Cool Grey (smaller)
marker_style = '.';
color_valid = [0.85 0.65 0.10];     % Goldenrod
color_invalid = [0.50 0.50 0.50];   % Cool Grey
color_labels = global_cfg.visualization.colors.labels;  % Black
line_width = global_cfg.visualization.line_width;

%% Extract parameters from results
% Handle both new format (mc_params) and legacy format (inputs.amplitudes/phases)
if isfield(results, 'mc_params')
    % New format (from run_bode_monte_carlo directly)
    alpha = results.mc_params.phases.alpha_T3_de_novo_synthesis;
    beta_T4 = results.mc_params.amplitudes.beta_T4_de_novo_synthesis_fold;
elseif isfield(results, 'inputs')
    % Legacy format (from load_monte_carlo_results with conversion)
    alpha = results.inputs.phases.alpha_T3_de_novo_synthesis;
    beta_T4 = results.inputs.amplitudes.beta_T4_de_novo_synthesis_fold;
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

%% Filter by phase (same as Figure 4b/3c)
% Only plot points with valid fT3B phase
phase_valid = (fT3B_phase >= bounds.fT3B_phase_min & ...
               fT3B_phase <= bounds.fT3B_phase_max);

fprintf('Phase-filtered points: %d/%d (%.1f%%)\n', ...
    sum(phase_valid), length(phase_valid), 100*sum(phase_valid)/length(phase_valid));

%% Among phase-filtered points, determine PAR validity
% Subdivide by ratio bounds
ratio_valid = (PAR >= bounds.ratio_min & ...
               PAR <= bounds.ratio_max);

% Indices for each category (within phase-valid set)
valid_idx = phase_valid & ratio_valid;      % Goldenrod (physiological)
invalid_idx = phase_valid & ~ratio_valid;   % Cool Grey (non-physiological)

fprintf('  PAR valid: %d (%.1f%% of phase-filtered)\n', ...
    sum(valid_idx), 100*sum(valid_idx)/sum(phase_valid));
fprintf('  PAR invalid: %d (%.1f%% of phase-filtered)\n', ...
    sum(invalid_idx), 100*sum(invalid_idx)/sum(phase_valid));

%% X-axis quantity: the single swept amplitude (no ratio -- see header)
beta_x = beta_T4;

%% Calculate and display parameter ranges for valid (Goldenrod) points
if sum(valid_idx) > 0
    fprintf('\n=== Parameter Ranges for Valid (Goldenrod) Points ===\n');

    % Alpha (phase) range
    alpha_valid = alpha(valid_idx);
    alpha_min_deg = min(alpha_valid);
    alpha_max_deg = max(alpha_valid);
    alpha_min_h = alpha_min_deg / 15;
    alpha_max_h = alpha_max_deg / 15;
    fprintf('Alpha (phase): [%.2f°, %.2f°] = [%.2fh, %.2fh]\n', ...
        alpha_min_deg, alpha_max_deg, alpha_min_h, alpha_max_h);

    % Beta (X-axis) range
    beta_x_valid = beta_x(valid_idx);
    beta_x_min = min(beta_x_valid);
    beta_x_max = max(beta_x_valid);
    fprintf('Beta (T4 de novo synthesis): [%.4f, %.4f] (fold change)\n', ...
        beta_x_min, beta_x_max);
    fprintf('  Log10 range: [%.2f, %.2f]\n', log10(beta_x_min), log10(beta_x_max));
    fprintf('=====================================================\n\n');
else
    fprintf('No valid (Goldenrod) points found.\n\n');
end

%% Convert phase from degrees to hours for plotting
% Use original phase values for symmetric -12h to +12h display
alpha_hours = alpha / 15;  % Convert degrees to hours

%% Create figure (or render into provided axes for composite figures)
if ~isempty(p.Results.ParentAxes)
    ax = p.Results.ParentAxes;
    fig = ancestor(ax, 'figure');
    axes(ax);  %#ok<LAXES> make the target tile current so unqualified plot calls land in it
else
    fig = figure('Position', fig_pos);
end

% Plot PAR-invalid first (background - smaller, Cool Grey)
if sum(invalid_idx) > 0
    scatter(beta_x(invalid_idx), alpha_hours(invalid_idx), ...
        marker_size_invalid, color_invalid, marker_style);
end
hold on;

% Plot PAR-valid on top (foreground - larger, Goldenrod)
if sum(valid_idx) > 0
    scatter(beta_x(valid_idx), alpha_hours(valid_idx), ...
        marker_size_valid, color_valid, marker_style);
end

hold off;

%% Formatting
xlabel(param_label('beta', 'DNS'), ...
    'FontSize', font_size_labels, ...
    'FontName', font_family, ...
    'Color', color_labels);

ylabel(param_label('alpha', ''), ...
    'FontSize', font_size_labels, ...
    'FontName', font_family, ...
    'Color', color_labels);

if ~isempty(p.Results.Title)
    title(p.Results.Title, ...
        'FontSize', font_size_labels, ...
        'FontName', font_family);
end

% Set axis properties
ax = gca;
ax.FontSize = font_size_ticks;
ax.FontName = font_family;
ax.LineWidth = line_width;
ax.XColor = color_labels;
ax.YColor = color_labels;

% Log scale for X-axis (beta), linear for Y-axis (phase in hours)
set(ax, 'XScale', 'log');
ax.XMinorGrid = 'off';  % Show only major grid lines

% Auto-fit axes to plotted data
axis tight;

box on;
grid on;

%% Save if requested
if ~isempty(p.Results.SaveAs)
    drawnow;  % Flush graphics pipeline
    savefig(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end
