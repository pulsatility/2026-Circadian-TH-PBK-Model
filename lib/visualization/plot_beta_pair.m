function ax = plot_beta_pair(results, varargin)
% PLOT_BETA_PAIR Log-log scatter of two beta amplitudes, blue / green by
% whether fT4B falls inside the Figure 4 fT4B range
%
% Raw beta (DNS) vs beta (IC) over the admissible points. Green is drawn first and blue on
% top, as in Figure 6's former pairwise panels. beta (DNS) is the T4 DNS
% fold (T3 DNS is fixed at 1).
%
% Syntax:
%   ax = plot_beta_pair(results, 'ParentAxes', ax, 'Fig4DataPath', p)
%
% Used by: generate_figure_5 (panel E)
%
% See also: select_beta_groups

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
sel = select_beta_groups(results, bounds, p.Results.Fig4DataPath);
x = sel.beta_de_novo; y = sel.beta_intrathyroidal;

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
k = sel.outside_fig4;
scatter(ax, x(k), y(k), 3, v.colors.fig4_outside, 'filled', 'MarkerFaceAlpha', 0.3);
k = sel.within_fig4;
scatter(ax, x(k), y(k), 3, v.colors.fig4_within, 'filled', 'MarkerFaceAlpha', 0.3);
set(ax, 'XScale', 'log', 'YScale', 'log');
lims = [1e-3 1e3];
xlim(ax, lims); ylim(ax, lims);
t = [1e-2 1 1e2]; lab = {'10^{-2}', '10^{0}', '10^{2}'};
ax.XTick = t; ax.XTickLabel = lab; ax.YTick = t; ax.YTickLabel = lab;
xlabel(ax, param_label('beta', 'DNS'), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, param_label('beta', 'IC'), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.TickDir = 'in';
ax.XTickLabelRotation = 0;
box(ax, 'on'); grid(ax, 'off');
end
