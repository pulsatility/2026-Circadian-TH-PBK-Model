function fig = plot_parameter_oscillations(t_hours, proc, varargin)
% PLOT_PARAMETER_OSCILLATIONS Plot individual biological process oscillations
%
% Creates a single-axis plot showing the 4 individual biological input
% processes as percentage change from baseline over 48h.
%
% Syntax:
%   fig = plot_parameter_oscillations(t_hours, proc)
%   fig = plot_parameter_oscillations(t_hours, proc, 'FigurePosition', [100 100 800 500])
%
% Inputs:
%   t_hours - Time vector in hours (0-48)
%   proc    - Process struct with fields: beta_T4_denovo_fold, alpha_T4_denovo,
%             beta_T3_denovo_fold, alpha_T3_denovo, beta_intra_fold,
%             alpha_T3_intra, beta_extra_fold, alpha_T3_extra
%
% Optional Name-Value Pairs:
%   'FigurePosition' - Figure position [x y w h] (default: [100 100 800 500])
%
% See also: run_time_domain_simulation, generate_figure_9

%% Parse inputs
p = inputParser;
addRequired(p, 't_hours', @isnumeric);
addRequired(p, 'proc', @isstruct);
addParameter(p, 'FigurePosition', [100 100 800 500], @(x) isnumeric(x) && length(x) == 4);
parse(p, t_hours, proc, varargin{:});

%% Style constants
font_family = 'Helvetica';
font_size_labels = 24;
font_size_ticks = 24;
color_labels = [0.15 0.15 0.15];
line_width = 2;

% Colorblind-friendly palette
color_T4_synth  = [0.00 0.27 0.60];  % Royal Blue
color_T3_synth  = [0.85 0.33 0.10];  % Vermilion
color_intra     = [0.00 0.60 0.50];  % Teal
color_extra     = [0.80 0.60 0.00];  % Goldenrod

%% Compute percentage oscillations (fold * 100 * sin(...))
pct_T4_synth = proc.beta_T4_denovo_fold * 100 * sin(2*pi*(t_hours/24 + proc.alpha_T4_denovo/360));
pct_T3_synth = proc.beta_T3_denovo_fold * 100 * sin(2*pi*(t_hours/24 + proc.alpha_T3_denovo/360));
pct_intra    = proc.beta_intra_fold * 100 * sin(2*pi*(t_hours/24 + proc.alpha_T3_intra/360));
pct_extra    = proc.beta_extra_fold * 100 * sin(2*pi*(t_hours/24 + proc.alpha_T3_extra/360));

%% Create figure
fig = figure('Position', p.Results.FigurePosition);
hold on;

plot(t_hours, pct_T4_synth, '-', 'Color', color_T4_synth, 'LineWidth', line_width, ...
    'DisplayName', 'T4 Synthesis');
plot(t_hours, pct_T3_synth, '-', 'Color', color_T3_synth, 'LineWidth', line_width, ...
    'DisplayName', 'T3 Synthesis');
plot(t_hours, pct_intra, '-', 'Color', color_intra, 'LineWidth', line_width, ...
    'DisplayName', 'Intrathyroidal Conversion');
plot(t_hours, pct_extra, '-', 'Color', color_extra, 'LineWidth', line_width, ...
    'DisplayName', 'Extrathyroidal Conversion');

hold off;

%% Configure axes
ax = gca;
xlabel('Time of Day (hours)', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
ylabel('% Change from Baseline', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
title('Parameter Oscillations', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);

xlim([0 48]);
xticks(0:4:48);

set(ax, 'FontName', font_family, 'FontSize', font_size_ticks, ...
    'XColor', color_labels, 'YColor', color_labels, 'LineWidth', line_width);

legend('Location', 'best', 'FontName', font_family, 'FontSize', 16);
box on;

end
