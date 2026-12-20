function fig = plot_parameter_distribution_2d_ratio(results, varargin)
% PLOT_PARAMETER_DISTRIBUTION_2D_RATIO Plot 2D phase vs amplitude ratio
%
% Shows relationship between phase (alpha) and the ratio of beta amplitudes
% (T4 de novo / intrathyroidal conversion) for physiologically valid outputs.
% Corresponds to paper Figure 4e.
%
% Syntax:
%   fig = plot_parameter_distribution_2d_ratio(results)
%   fig = plot_parameter_distribution_2d_ratio(results, 'Bounds', bounds)
%   fig = plot_parameter_distribution_2d_ratio(..., 'Title', 'My Plot')
%
% Inputs:
%   results - Monte Carlo results structure from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'Bounds'  - Bounds structure (default: config_filtering_bounds())
%   'Title'   - Plot title (default: '')
%   'SaveAs'  - Filename to save (.fig) (default: '', no save)
%   'FigurePosition' - Figure position [x y width height] (default: [100 100 800 600])
%   'ValidColor', 'InvalidColor' - Point colours (default goldenrod / cool grey)
%   'Grid'    - Draw the grid (default: true)
%
% Outputs:
%   fig - Figure handle
%
% Colors:
%   Goldenrod [0.85 0.65 0.10]: PAR valid (physiological)
%   Cool Grey [0.50 0.50 0.50]: PAR invalid (non-physiological)
%
% Example:
%   % Figure 4e: Phase vs amplitude ratio
%   fig = plot_parameter_distribution_2d_ratio(results, ...
%       'SaveAs', 'outputs/Figure_4e_parameter_distribution_2d_ratio.fig');
%
% See also: plot_parameter_distribution_2d

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'SaveAs', '', @ischar);
addParameter(p, 'FigurePosition', [100 100 800 600], @isnumeric);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));  % Render into existing axes (for composite figures)
addParameter(p, 'ValidColor', [0.85 0.65 0.10], @(x) isnumeric(x) && numel(x) == 3);    % PAR-valid points
addParameter(p, 'InvalidColor', [0.50 0.50 0.50], @(x) isnumeric(x) && numel(x) == 3);  % PAR-invalid points
addParameter(p, 'Grid', true, @islogical);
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
color_valid = p.Results.ValidColor;      % default Goldenrod
color_invalid = p.Results.InvalidColor;  % default Cool Grey
color_labels = global_cfg.visualization.colors.labels;  % Black
line_width = global_cfg.visualization.line_width;

%% Extract parameters from results
% Handle both new format (mc_params) and legacy format (inputs.amplitudes/phases)
if isfield(results, 'mc_params')
    % New format (from run_bode_monte_carlo directly)
    alpha = results.mc_params.phases.alpha_T3_de_novo_synthesis;
    beta_T4 = results.mc_params.amplitudes.beta_T4_de_novo_synthesis_fold;
    beta_conv = results.mc_params.amplitudes.beta_T4_to_T3_intrathyroidal_fold;
elseif isfield(results, 'inputs')
    % Legacy format (from load_monte_carlo_results with conversion)
    alpha = results.inputs.phases.alpha_T3_de_novo_synthesis;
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

%% Calculate beta ratio (T4 de novo / intrathyroidal conversion)
beta_ratio = beta_T4 ./ beta_conv;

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

    % Beta ratio (Y-axis) range
    beta_ratio_valid = beta_ratio(valid_idx);
    beta_ratio_min = min(beta_ratio_valid);
    beta_ratio_max = max(beta_ratio_valid);
    fprintf('Beta ratio (T4 de novo / intrathyroidal): [%.4f, %.4f] (fold change)\n', ...
        beta_ratio_min, beta_ratio_max);
    fprintf('  Log10 range: [%.2f, %.2f]\n', log10(beta_ratio_min), log10(beta_ratio_max));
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
    scatter(beta_ratio(invalid_idx), alpha_hours(invalid_idx), ...
        marker_size_invalid, color_invalid, marker_style);
end
hold on;

% Plot PAR-valid on top (foreground - larger, Goldenrod)
if sum(valid_idx) > 0
    scatter(beta_ratio(valid_idx), alpha_hours(valid_idx), ...
        marker_size_valid, color_valid, marker_style);
end

hold off;

%% Formatting
xlabel('\beta_{T4 DNS} / \beta_{IC}', ...  % DNS/IC = de novo synthesis / intrathyroidal conversion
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

% Log scale for Y-axis (beta ratio), linear for X-axis (phase/hours)
set(ax, 'XScale', 'log');
ax.XMinorGrid = 'off';  % Show only major grid lines

% Auto-fit axes to plotted data, then round the log X limits OUT to whole
% decades and label them. Bare `axis tight` left only three ticks
% (10^-5, 10^0, 10^5) across ~12 decades, which is far too sparse to read a
% position off. This axis spans too many decades to label every one, so show
% every OTHER decade -- the same thinning rule Figures 5 and 6 use on their
% crowded polar spokes -- always including the enclosing first and last.
axis tight;
x_lo = floor(log10(ax.XLim(1)));
x_hi = ceil(log10(ax.XLim(2)));
ax.XLim = [10^x_lo, 10^x_hi];
x_decades = x_lo:x_hi;
if numel(x_decades) > 8
    % Thin to every other decade, anchored at the top so the last is kept.
    keep = fliplr(x_hi:-2:x_lo);
else
    keep = x_decades;
end
ax.XTick = 10.^keep;
% Blank the LOWEST tick's label: it sits in the bottom-left corner of the tight
% axis and crowds the neighbouring panel's y-axis, the same reason
% plot_phase_relationship's 'BlankOutermostYTick' exists (Figures 5C/6C). The
% tick mark itself is kept -- only the text is hidden.
x_tick_labels = arrayfun(@(e) sprintf('10^{%d}', e), keep, 'UniformOutput', false);
x_tick_labels{1} = '';
ax.XTickLabel = x_tick_labels;
% Minor ticks off: with the axis now snapped to whole decades, MATLAB draws a
% minor tick at every 2..9 within each of the ~12 decades, which at this width
% merges into a solid black band along the top and bottom spines. Only the
% labelled decades should carry ticks.
ax.XAxis.MinorTick = 'off';

box on;
if p.Results.Grid, grid on; else, grid off; end

%% Save if requested
if ~isempty(p.Results.SaveAs)
    drawnow;  % Flush graphics pipeline
    savefig(fig, p.Results.SaveAs);
    fprintf('Figure saved: %s\n', p.Results.SaveAs);
end

end
