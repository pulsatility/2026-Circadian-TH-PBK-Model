function fig = plot_bode_frequency_response(results, sample_idx, compartments, varargin)
% PLOT_BODE_FREQUENCY_RESPONSE Bode magnitude/phase vs frequency for a single sample
%
% Rebuilds the state-space system for a single Monte Carlo sample and sweeps
% across frequencies to generate Bode magnitude and phase plots.
%
% Syntax:
%   fig = plot_bode_frequency_response(results, sample_idx, compartments)
%   fig = plot_bode_frequency_response(results, 1, ...
%       {struct('t4', 'fT4B', 't3', 'fT3B', 'label', 'Body Blood')}, ...
%       'FreqRange', [-4 10])
%
% Inputs:
%   results      - Monte Carlo results structure (from run_bode_monte_carlo)
%   sample_idx   - Index of the Monte Carlo sample to plot
%   compartments - Cell array of structs, each with fields:
%                  .t4    - T4 field name (e.g., 'fT4B')
%                  .t3    - T3 field name (e.g., 'fT3B')
%                  .label - Display label (e.g., 'Body Blood')
%
% Optional Name-Value Pairs:
%   'FreqRange'      - [min max] log10 exponents (default: [-4 10])
%   'FigurePosition' - Figure position [x y w h] (default: [100 100 800 600])
%
% Outputs:
%   fig - Figure handle
%
% Notes:
%   - This function is computationally heavier (~10-30s) because it must
%     run setup_state_space_matrices (ODE simulation + fsolve) to rebuild
%     the state-space system.
%   - Frequency sweep uses logspace over the specified range with 200 points.
%   - Magnitude is expressed as percentage of steady-state level.
%
% See also: generate_figure_9,
%           setup_state_space_matrices, create_B_matrix

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addRequired(p, 'sample_idx', @(x) isnumeric(x) && isscalar(x) && x > 0);
addRequired(p, 'compartments', @iscell);
addParameter(p, 'FreqRange', [-4 10], @(x) isnumeric(x) && length(x) == 2);
addParameter(p, 'FigurePosition', [100 100 800 600], @(x) isnumeric(x) && length(x) == 4);
parse(p, results, sample_idx, compartments, varargin{:});

freq_range = p.Results.FreqRange;

%% Field-to-index mapping for output rows
field_index_map = struct(...
    'fT4B', 1, 'fT3B', 2, 'fT4T', 3, 'fT3T', 4, ...
    'TotalT4B', 5, 'TotalT3B', 6, ...
    'T4RBT', 7, 'T3RBT', 8, 'T4LT', 9, 'T3LT', 10);

%% Style constants (matching all other figures)
font_family = 'Helvetica';
font_size_labels = 24;
font_size_ticks = 24;
color_labels = [0.15 0.15 0.15];  % Dark Charcoal
color_T4 = [0.00 0.27 0.60];     % Royal Blue
color_T3 = [0.85 0.33 0.10];     % Vermilion
line_width = 2;

%% Rebuild state-space system
fprintf('  Rebuilding state-space system (ODE + fsolve)...\n');
[param, y0] = initialize_pbk_model();
[A, C, D, steady_state_level, ~, y_ss] = setup_state_space_matrices(param, y0);

%% Extract input parameters for this sample (with defaults for legacy data)
% Field mapping matches run_bode_monte_carlo.m:106-119
i = sample_idx;

% Amplitude defaults (0 = no oscillation from that process)
amp = results.inputs.amplitudes;
beta_intrathyroidal = safe_field(amp, 'beta_T4_to_T3_intrathyroidal_fold', i, 0);
beta_T4_de_novo     = safe_field(amp, 'beta_T4_de_novo_synthesis_fold', i, 0);
beta_T3_de_novo     = safe_field(amp, 'beta_T3_de_novo_synthesis_fold', i, 0);
beta_RB             = safe_field(amp, 'beta_T4_to_T3_RB_fold', i, 0);
beta_liver          = safe_field(amp, 'beta_T4_to_T3_liver_fold', i, 0);

% Apply same max-amplitude capping as run_time_domain_simulation
max_allowed = 0.9999;
raw_amplitudes = [beta_intrathyroidal, beta_T4_de_novo, beta_T3_de_novo, beta_RB, beta_liver];
max_amp = max(abs(raw_amplitudes));
if max_amp > max_allowed
    scaling_factor = max_allowed / max_amp;
    beta_intrathyroidal = beta_intrathyroidal * scaling_factor;
    beta_T4_de_novo     = beta_T4_de_novo * scaling_factor;
    beta_T3_de_novo     = beta_T3_de_novo * scaling_factor;
    beta_RB             = beta_RB * scaling_factor;
    beta_liver          = beta_liver * scaling_factor;
end

% Phase defaults (0 degrees = reference phase)
ph = results.inputs.phases;
alpha_T3_de_novo       = safe_field(ph, 'alpha_T3_de_novo_synthesis', i, 0);
alpha_T4_de_novo       = safe_field(ph, 'alpha_T4_de_novo_synthesis', i, 0);
alpha_T3_intrathyroidal = safe_field(ph, 'alpha_T3_intrathyroidal', i, 0);
alpha_T4_intrathyroidal = safe_field(ph, 'alpha_T4_intrathyroidal', i, 0);
alpha_T3_RB            = safe_field(ph, 'alpha_T3_RB', i, 0);
alpha_T4_RB            = safe_field(ph, 'alpha_T4_RB', i, 0);
alpha_T3_liver         = safe_field(ph, 'alpha_T3_liver', i, 0);
alpha_T4_liver         = safe_field(ph, 'alpha_T4_liver', i, 0);

B = create_B_matrix(y_ss, param, ...
    beta_intrathyroidal, beta_T4_de_novo, beta_T3_de_novo, ...
    beta_RB, beta_liver, ...
    alpha_T3_de_novo, alpha_T4_de_novo, ...
    alpha_T3_intrathyroidal, alpha_T4_intrathyroidal, ...
    alpha_T3_RB, alpha_T4_RB, ...
    alpha_T3_liver, alpha_T4_liver);

%% Create state-space system and compute Bode response
freq = logspace(freq_range(1), freq_range(2), 200);  % frequency in 1/day
w = 2 * pi * freq / (3600 * 24);                     % convert to rad/s

fprintf('  Computing Bode response across %d frequencies...\n', length(freq));
evalc('sys = ss(A, B, C, D); [mag, phase] = bode(sys, w);');
mag = squeeze(mag);      % 10 x 200
phase = squeeze(phase);  % 10 x 200

% Convert magnitude to percentage of steady-state level
pct_change = mag ./ steady_state_level * 100;

%% Create figure with 2 vertical subplots per compartment (T4+T3 overlaid)
n_comp = length(compartments);
n_subplots = 2 * n_comp;

fig = figure('Position', p.Results.FigurePosition);
tl = tiledlayout(n_subplots, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

for c = 1:n_comp
    comp = compartments{c};
    t4_idx = field_index_map.(comp.t4);
    t3_idx = field_index_map.(comp.t3);

    % Subplot 1: Magnitude — T4 and T3 overlaid
    nexttile;
    semilogx(freq, pct_change(t4_idx, :), '-', 'Color', color_T4, 'LineWidth', line_width);
    hold on;
    semilogx(freq, pct_change(t3_idx, :), '-', 'Color', color_T3, 'LineWidth', line_width);
    xline(1, '--', 'Color', color_labels, 'LineWidth', 1);
    hold off;
    ylabel('Magnitude (%)', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
    set(gca, 'FontName', font_family, 'FontSize', font_size_ticks, ...
        'XColor', color_labels, 'YColor', color_labels, 'LineWidth', line_width, ...
        'XMinorGrid', 'off', 'YMinorGrid', 'off');
    grid on;

    % Subplot 2: Phase (hours) — T4 and T3 overlaid
    nexttile;
    semilogx(freq, phase(t4_idx, :) / 15, '-', 'Color', color_T4, 'LineWidth', line_width);
    hold on;
    semilogx(freq, phase(t3_idx, :) / 15, '-', 'Color', color_T3, 'LineWidth', line_width);
    xline(1, '--', 'Color', color_labels, 'LineWidth', 1);
    hold off;
    ylabel('Phase (h)', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
    set(gca, 'FontName', font_family, 'FontSize', font_size_ticks, ...
        'XColor', color_labels, 'YColor', color_labels, 'LineWidth', line_width, ...
        'XMinorGrid', 'off', 'YMinorGrid', 'off');
    grid on;
end

% Shared X-axis label at bottom
xlabel(tl, 'Frequency (1/day)', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);

fprintf('  Bode frequency response plot complete.\n');

end

function val = safe_field(s, field_name, idx, default_val)
% SAFE_FIELD Safely extract indexed field value with default
    if isfield(s, field_name)
        val = s.(field_name)(idx);
    else
        val = default_val;
    end
end
