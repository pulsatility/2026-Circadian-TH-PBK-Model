function ax = plot_beta_conversion_pair(results, varargin)
% PLOT_BETA_CONVERSION_PAIR Scatter of raw beta (EC) against raw beta (IC)
% for the points inside OR outside the Figure 4 fT4B range
%
% Raw amplitudes, no ratios (Figure 6E, F)
% (since 2026-11-27). The two groups overplot, so each gets its own panel:
% 'Group' 'inside' (blue) or 'outside' (green). Dashed lines at beta = 1.
% beta (EC) is the RB fold (RB and liver share one beta).
%
% Syntax:
%   ax = plot_beta_conversion_pair(results, 'Group', 'inside', 'ParentAxes', ax, 'Fig4DataPath', p)
%
% Used by: generate_figure_6 (E, F)
%
% See also: fT4_range_parameter

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Group', 'inside', @(x) ismember(x, {'inside', 'outside'}));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
[x, blue] = fT4_range_parameter(results, bounds, p.Results.Fig4DataPath, 'beta', 'IC');
y = fT4_range_parameter(results, bounds, p.Results.Fig4DataPath, 'beta', 'EC');
if strcmp(p.Results.Group, 'inside')
    k = blue; c = v.colors.fig4_within;
else
    k = ~blue; c = v.colors.fig4_outside;
end
fprintf('beta IC vs EC (%s): both below 1 in %.0f%% of %d points\n', ...
    p.Results.Group, 100*mean(x(k) < 1 & y(k) < 1), nnz(k));

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
scatter(ax, x(k), y(k), 3, c, 'filled', 'MarkerFaceAlpha', 0.4);
lims = [1e-2 1e3];
plot(ax, [1 1], lims, '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
plot(ax, lims, [1 1], '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
set(ax, 'XScale', 'log', 'YScale', 'log');
xlim(ax, lims); ylim(ax, lims);
t = [1e-2 1 1e2]; lab = {'10^{-2}', '10^{0}', '10^{2}'};
ax.XTick = t; ax.XTickLabel = lab; ax.YTick = t; ax.YTickLabel = lab;
xlabel(ax, param_label('beta', 'IC'), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, param_label('beta', 'EC'), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.TickDir = 'in';
ax.XTickLabelRotation = 0;
box(ax, 'on'); grid(ax, 'off');
end
