function build_figure_2_panels(compass_folder)
% BUILD_FIGURE_2_PANELS Write the per-parameter panels that Figure 2 is built from.
%
% Figure 2 is a single-parameter sweep: each of 20 model parameters is
% perturbed with a 24 h sinusoid and the fT4B/fT3B response is read off the
% linearised model. This function draws one compass plot per parameter and the
% Panel G summary scatter, and saves them as .fig files. generate_figure_2 then
% stitches those files into the paper composite.
%
% The sweep is deterministic (no Monte Carlo), so these panels are always
% rebuilt from the model rather than archived.
%
% Syntax:
%   build_figure_2_panels()                 % writes outputs/figure_2_compass/
%   build_figure_2_panels(compass_folder)
%
% Files written (compass_folder/):
%   fT4B_fT3B/fT4B_fT3B_<param>.fig   one compass plot per swept parameter
%   Figure_2G.fig                     phase difference vs PAR, all parameters
%
% See also: compute_figure_2_parameter_sweep, create_compass_plot, generate_figure_2

cfg = config_pbk_analysis();
if nargin < 1 || isempty(compass_folder)
    compass_folder = cfg.output.main_folder;
end
compass_folder = resolve_output_folder(compass_folder);
panel_folder = fullfile(compass_folder, 'fT4B_fT3B');
if ~exist(panel_folder, 'dir')
    mkdir(panel_folder);
end

sweep = compute_figure_2_parameter_sweep();

%% Panels A-F: one compass plot per parameter
% fT4B is the reference arrow at radius 3; fT3B's radius is 3 + log10(PAR), so
% an fT3B arrow longer than fT4B's means fT3B oscillates with the larger
% relative amplitude. Phases are bode()'s raw output.
for k = 1:numel(sweep)
    opts.title = sprintf('fT4B/fT3B %s', sweep(k).name);
    opts.save_path = fullfile(panel_folder, sprintf('fT4B_fT3B_%s.fig', sweep(k).name));
    fig = create_compass_plot(sweep(k).phase_fT4B_raw, sweep(k).phase_fT3B_raw, ...
                              3, 3 + log10(sweep(k).PAR), opts);
    close(fig);
end

%% Panel G: fT4B - fT3B phase difference against PAR
% The difference is wrapped into [-12, 12) h with plain modulo, not PHASE_MOD,
% which would fold antiphase onto in-phase.
category_color = containers.Map(cfg.parameters.categories, ...
                                num2cell(cfg.parameters.colors, 2));

fig = figure('Visible', 'off');
ax = axes(fig);
hold(ax, 'on');

for k = 1:numel(sweep)
    x = mod(sweep(k).phase_diff_h + 12, 24) - 12;
    scatter(ax, x, sweep(k).PAR, 576, category_color(sweep(k).category), ...
        'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5);
end

% Gray band: PAR between 1/3 and 3, i.e. fT3B and fT4B amplitudes within 3x.
% Drawn after the points, as in the published panel.
band_x = [-12, 12];
band_y = [1/3, 3];
rectangle(ax, 'Position', [band_x(1), band_y(1), diff(band_x), diff(band_y)], ...
    'EdgeColor', 'k', 'LineWidth', 5);
fill(ax, band_x([1 1 2 2]), band_y([1 2 2 1]), [0.8 0.8 0.8], ...
    'EdgeColor', 'none', 'FaceAlpha', 0.5);

% Legend entries: one invisible marker per category.
legend_markers = gobjects(numel(cfg.parameters.categories), 1);
for c = 1:numel(cfg.parameters.categories)
    legend_markers(c) = plot(ax, nan, nan, 'o', 'MarkerSize', 24, 'LineWidth', 1.5, ...
        'MarkerFaceColor', category_color(cfg.parameters.categories{c}), ...
        'MarkerEdgeColor', 'k');
end
lgd = legend(ax, legend_markers, cfg.parameters.categories);
set(lgd, 'FontSize', cfg.fonts.legend_size, 'ItemTokenSize', cfg.fonts.legend_token_size, ...
    'TextColor', cfg.visualization.colors.labels);

xlabel(ax, '{\itfT4} - {\itfT3} phase difference (h)', 'FontSize', cfg.fonts.axis_label_size);
ylabel(ax, 'PAR', 'FontSize', cfg.fonts.axis_label_size);
set(ax, 'YScale', cfg.scatter.y_scale, 'FontSize', cfg.fonts.tick_label_size, ...
    'LineWidth', 2, 'XColor', cfg.visualization.colors.labels, ...
    'YColor', cfg.visualization.colors.labels, 'Box', 'on');
xlim(ax, [-13, 13]);
xticks(ax, -12:3:12);
ylim(ax, [0.01, 1500]);

savefig(fig, fullfile(compass_folder, 'Figure_2G.fig'));
close(fig);

fprintf('Figure 2 panels written to %s\n', compass_folder);
end
