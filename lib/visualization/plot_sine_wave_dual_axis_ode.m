function fig = plot_sine_wave_dual_axis_ode(t_hours, t4_signal, t3_signal, varargin)
% PLOT_SINE_WAVE_DUAL_AXIS_ODE Plot ODE time-domain output with dual Y-axes
%
% Creates a dual-Y-axis plot showing T4 (left, Royal Blue) and T3 (right,
% Vermilion) from ODE simulation output over a time window.
%
% Syntax:
%   fig = plot_sine_wave_dual_axis_ode(t_hours, t4_signal, t3_signal)
%   fig = plot_sine_wave_dual_axis_ode(t_hours, t4_signal, t3_signal, ...
%       'T4Label', 'fT4 Blood', 'T3Label', 'fT3 Blood', 'Title', 'Body Blood')
%
% Inputs:
%   t_hours   - Time vector in hours
%   t4_signal - T4 concentration signal
%   t3_signal - T3 concentration signal
%
% Optional Name-Value Pairs:
%   'T4Label'        - Y-axis label for T4 (default: 'T4')
%   'T3Label'        - Y-axis label for T3 (default: 'T3')
%   'Title'          - Plot title (default: '')
%   'FigurePosition' - Figure position [x y w h] (default: [100 100 800 500])
%   'ShowT4Axis'     - Show left Y-axis label/ticks (default: true)
%   'ShowT3Axis'     - Show right Y-axis label/ticks (default: true)
%   'ShowXLabel'     - Show X-axis text label (default: true; ticks always visible)
%   'ParentAxes'     - Axes handle to render into (composite mode). When supplied
%                      no standalone figure is created and the config fonts/line
%                      width are used instead of the legacy 24 pt standalone size.
%                      Default [] (standalone: a new 24 pt figure is created).
%
% See also: generate_figure_9

%% Parse inputs
p = inputParser;
addRequired(p, 't_hours', @isnumeric);
addRequired(p, 't4_signal', @isnumeric);
addRequired(p, 't3_signal', @isnumeric);
addParameter(p, 'T4Label', 'T4', @ischar);
addParameter(p, 'T3Label', 'T3', @ischar);
addParameter(p, 'Title', '', @ischar);
addParameter(p, 'FigurePosition', [100 100 800 500], @(x) isnumeric(x) && length(x) == 4);
addParameter(p, 'MaxFrac', [], @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
addParameter(p, 'TshSignal', [], @(x) isempty(x) || isnumeric(x));
addParameter(p, 'TshColor', [0.60 0.60 0.60], @(x) isnumeric(x) && length(x) == 3);   % light grey: a reference, not data (since 2026-12-04)
addParameter(p, 'ShowT4Axis', true, @islogical);
addParameter(p, 'ShowT3Axis', true, @islogical);
addParameter(p, 'ShowXLabel', true, @islogical);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
parse(p, t_hours, t4_signal, t3_signal, varargin{:});

composite_mode = ~isempty(p.Results.ParentAxes);

%% Style constants (matching all other figures)
% Composite mode inherits the global config fonts (8 pt at final print size) so
% Figure 9 matches Figures 3-7; standalone mode keeps the legacy 24 pt size.
color_labels = [0.15 0.15 0.15];  % Dark Charcoal
color_T4 = [0.00 0.27 0.60];     % Royal Blue
color_T3 = [0.85 0.33 0.10];     % Vermilion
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

%% Create figure or use provided axes
if composite_mode
    ax = p.Results.ParentAxes;
    fig = [];  % no standalone figure created
else
    fig = figure('Position', p.Results.FigurePosition);
    ax = gca;
end

%% Plot T4 on left Y-axis
yyaxis(ax, 'left');
plot(ax, t_hours, t4_signal, '-', 'Color', color_T4, 'LineWidth', line_width);
ylabel(ax, p.Results.T4Label, 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_T4);
ax.YColor = color_T4;

%% Plot T3 on right Y-axis
yyaxis(ax, 'right');
plot(ax, t_hours, t3_signal, '-', 'Color', color_T3, 'LineWidth', line_width);
ylabel(ax, p.Results.T3Label, 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_T3);
ax.YColor = color_T3;

%% Configure X-axis and general axes
xlabel(ax, 'Time of day (h)', 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
xlim(ax, [0 48]);
xticks(ax, 0:6:48);

% Apply shared axis styling
set(ax, 'FontName', font_family, 'FontSize', font_size_ticks, ...
    'XColor', color_labels, 'LineWidth', line_width);

%% Title
if ~isempty(p.Results.Title)
    title(ax, p.Results.Title, 'FontName', font_family, 'FontSize', font_size_labels, 'Color', color_labels);
end

%% Equalize Y-axis percentage variation across both axes
% Use last 24h of signal as steady state
last24  = t_hours >= (t_hours(end) - 24);
t4_ss   = t4_signal(last24);
t3_ss   = t3_signal(last24);

t4_mesor = mean(t4_ss);
t3_mesor = mean(t3_ss);
t4_amp   = (max(t4_ss) - min(t4_ss)) / 2;
t3_amp   = (max(t3_ss) - min(t3_ss)) / 2;

if ~isempty(p.Results.MaxFrac)
    max_frac = p.Results.MaxFrac;
else
    t4_frac  = t4_amp / t4_mesor;
    t3_frac  = t3_amp / t3_mesor;
    max_frac = max(t4_frac, t3_frac) * 1.2;  % 20% padding so neither signal is clipped
end

yyaxis(ax, 'left');
ylim(ax, [t4_mesor * (1 - max_frac), t4_mesor * (1 + max_frac)]);

%% TSH overlay (left axis, thin dashed gray)
if ~isempty(p.Results.TshSignal)
    hold(ax, 'on');
    tsh_scaled = t4_mesor + p.Results.TshSignal * (t4_mesor * max_frac);
    plot(ax, t_hours, tsh_scaled, '--', 'Color', p.Results.TshColor, 'LineWidth', line_width, 'Tag', 'tsh');
    hold(ax, 'off');
end

yyaxis(ax, 'right');
ylim(ax, [t3_mesor * (1 - max_frac), t3_mesor * (1 + max_frac)]);

box(ax, 'on');

%% Apply selective axis visibility (keep axis lines, colors, and ticks;
%% hide only tick numbers and labels)
if ~p.Results.ShowT4Axis
    yyaxis(ax, 'left');
    set(ax, 'YTickLabel', {});
    ylabel(ax, '');
end

if ~p.Results.ShowT3Axis
    yyaxis(ax, 'right');
    set(ax, 'YTickLabel', {});
    ylabel(ax, '');
end

if ~p.Results.ShowXLabel
    xlabel(ax, '');
end

end
