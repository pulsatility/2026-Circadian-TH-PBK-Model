function ax = plot_alpha_raw_pair(results, varargin)
% PLOT_ALPHA_RAW_PAIR Scatter of two raw phases (alpha, h) for the points
% whose fT3 rhythm is led by one source, blue / green by the Figure 4 fT4B
% range
%
% Raw phases, no differences. 'Pair' picks the axes: 'DNS-IC' (x = alpha DNS,
% y = alpha IC), 'DNS-EC' or 'IC-EC'. 'Group' picks the points by the largest
% source of the fT3 rhythm ('DNS', 'IC' or 'EC'; the same split as Figure 6D,
% from compute_fT3_source_contributions) and is written as the panel title.
% Green is drawn first, blue on top.
%
% Syntax:
%   ax = plot_alpha_raw_pair(results, 'Pair', 'DNS-IC', 'Group', 'IC', ...
%            'ParentAxes', ax, 'Fig4DataPath', p)
%
% Used by: generate_figure_s1 (rows 3-5)
%
% See also: plot_fT4_range_parameter_hist

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Pair', 'DNS-IC', @(x) ismember(x, {'DNS-IC', 'DNS-EC', 'IC-EC'}));
addParameter(p, 'Group', 'DNS', @(x) ismember(x, {'DNS', 'IC', 'EC'}));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
names = strsplit(p.Results.Pair, '-');
[x, blue, src] = fT4_range_parameter(results, bounds, p.Results.Fig4DataPath, 'alpha', names{1});
y = fT4_range_parameter(results, bounds, p.Results.Fig4DataPath, 'alpha', names{2});
led = src.biggest(:) == find(strcmp(p.Results.Group, {'DNS', 'IC', 'EC'}));

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
k = led & ~blue;
scatter(ax, x(k), y(k), 3, v.colors.fig4_outside, 'filled', 'MarkerFaceAlpha', 0.3);
k = led & blue;
scatter(ax, x(k), y(k), 3, v.colors.fig4_within, 'filled', 'MarkerFaceAlpha', 0.5);
xlim(ax, [-12 12]); ylim(ax, [-12 12]); axis(ax, 'square');
ax.XTick = -12:6:12; ax.YTick = -12:6:12;
% Both axes start at -12, so the two -12 labels meet in the corner and read
% as "-12-12". Blank the y one: the x label at the corner serves both.
ax.YTickLabel = {'', '-6', '0', '6', '12'};
title(ax, [p.Results.Group '-led'], 'FontSize', v.font.tick_size, ...
    'FontName', v.font.family, 'FontWeight', 'normal', 'Color', v.colors.labels);
xlabel(ax, param_label('alpha', names{1}), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, param_label('alpha', names{2}), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.TickDir = 'in';
ax.XTickLabelRotation = 0;
box(ax, 'on'); grid(ax, 'off');
end
