function ax = plot_fT4_range_parameter_hist(results, varargin)
% PLOT_FT4_RANGE_PARAMETER_HIST Stacked histogram of one raw beta or alpha,
% blue / green by whether fT4B falls inside the Figure 4 fT4B range
%
% Raw parameter values, no ratios or differences: one panel per process
% (DNS, IC, EC). Bars are stacked blue (inside) under green (outside), the
% same style as plot_fT3_source_share. beta is drawn on a log10 axis with a
% dashed line at beta = 1; alpha in hours on [-12, 12]. Conversion phases use
% the T3 perspective (alpha_T3_intrathyroidal, alpha_T3_RB; RB and liver
% share one phase); DNS uses alpha_T4_de_novo_synthesis. beta (DNS) is the
% T4 DNS fold; beta (EC) is the RB fold (RB and liver share one beta).
%
% Syntax:
%   ax = plot_fT4_range_parameter_hist(results, 'Parameter', 'beta', ...
%            'Process', 'IC', 'ParentAxes', ax, 'Fig4DataPath', p)
%
% Required Name-Value Pairs:
%   'Parameter' - 'beta' or 'alpha'
%   'Process'   - 'DNS', 'IC' or 'EC'
%
% Optional Name-Value Pairs:
%   'Style' - 'stacked' (default; blue under green) or 'overlay': green, then
%             blue drawn over it, "0" count label hidden, as the fT4B phase
%             histogram (plot_phase_histograms, Figure 6B). alpha uses that
%             panel's 1 h bins on [-13, 13] h; beta keeps its log10 bins.
%
% Used by: generate_figure_s1 (rows 1-2), generate_figure_6 (B,
%          alpha DNS under the fT4B phase histogram, 'overlay')
%
% See also: plot_alpha_raw_pair, plot_fT3_source_share, select_beta_groups

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Parameter', 'beta', @(x) ismember(x, {'beta', 'alpha'}));
addParameter(p, 'Process', 'DNS', @(x) ismember(x, {'DNS', 'IC', 'EC'}));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'Style', 'stacked', @(x) ismember(x, {'stacked', 'overlay'}));
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
proc = p.Results.Process;
[vals, blue] = fT4_range_parameter(results, bounds, p.Results.Fig4DataPath, p.Results.Parameter, proc);

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
if strcmp(p.Results.Style, 'overlay')
    plot_overlay(ax, vals, blue, proc, p.Results.Parameter, v);
    return
end
if strcmp(p.Results.Parameter, 'beta')
    x = log10(vals); edges = -2:0.125:3;
else
    x = vals; edges = -12:1:12;
end
counts = [histcounts(x(blue), edges); histcounts(x(~blue), edges)]';
centres = edges(1:end-1) + diff(edges(1:2)) / 2;
b = bar(ax, centres, counts, 1, 'stacked', 'EdgeColor', v.colors.labels, 'LineWidth', v.line_width, 'FaceAlpha', 0.6);
b(1).FaceColor = v.colors.fig4_within; b(2).FaceColor = v.colors.fig4_outside;
ymax = 1.1 * max(sum(counts, 2));
ylim(ax, [0 ymax]); xlim(ax, edges([1 end]));

if strcmp(p.Results.Parameter, 'beta')
    plot(ax, [0 0], [0 ymax], '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
    ax.XTick = -2:3;
    ax.XTickLabel = {'10^{-2}', '', '10^{0}', '', '10^{2}', ''};
    xl = param_label('beta', proc);
else
    ax.XTick = -12:6:12;
    xl = param_label('alpha', proc);
end
xlabel(ax, xl, 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, 'Count', 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.TickDir = 'in';
ax.XTickLabelRotation = 0; ax.XTickMode = 'manual'; ax.YTickMode = 'auto';
box(ax, 'on'); grid(ax, 'off');
end

function plot_overlay(ax, vals, blue, proc, parameter, v)
% Same draw order, alpha and axis finish as plot_phase_histograms
if strcmp(parameter, 'beta')
    x = log10(vals); edges = -2:0.125:3;
else
    x = vals; edges = -13:1:13;
end
hg = histogram(ax, x(~blue), edges, 'FaceColor', v.colors.fig4_outside, ...
    'EdgeColor', v.colors.labels, 'LineWidth', v.line_width, 'FaceAlpha', 0.6);
hb = histogram(ax, x(blue), edges, 'FaceColor', v.colors.fig4_within, ...
    'EdgeColor', v.colors.labels, 'LineWidth', v.line_width, 'FaceAlpha', 0.6);
ymax = 1.1 * max([hg.Values hb.Values]);
ylim(ax, [0 ymax]);
if strcmp(parameter, 'beta')
    xlim(ax, edges([1 end]));
    plot(ax, [0 0], [0 ymax], '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
    ax.XTick = -2:3; ax.XTickLabel = {'10^{-2}', '', '10^{0}', '', '10^{2}', ''};
    xl = param_label('beta', proc);
else
    xlim(ax, [-12 12]); ax.XTick = -12:6:12;   % the paper's phase ticks
    xl = param_label('alpha', proc);
end
xlabel(ax, xl, 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, 'Count', 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.XTickLabelRotation = 0;
ax.XTickMode = 'manual'; ax.YTickMode = 'auto';
yt = ax.YTick; lab = arrayfun(@num2str, yt, 'UniformOutput', false); lab(yt == 0) = {''};
ax.YTick = yt; ax.YTickMode = 'manual'; ax.YTickLabel = lab; ax.YTickLabelMode = 'manual';
box(ax, 'on'); grid(ax, 'off');
end
