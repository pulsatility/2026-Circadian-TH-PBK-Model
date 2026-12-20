function ax = plot_fT3_source_share(results, varargin)
% PLOT_FT3_SOURCE_SHARE Histogram of the share of the fT3 rhythm made by conversion
%
% For every admissible point, the fair-split (Shapley) share of the fT3
% rhythm made by T4-to-T3 conversion (see compute_fT3_source_contributions).
% 0% = thyroid synthesis (DNS) makes all of it, 100% = conversion does.
% Bars are stacked blue / green by whether fT4B falls inside the Figure 4
% fT4B range, the same colouring as the paper's phase histograms.
%
% Syntax:
%   ax = plot_fT3_source_share(results, 'ParentAxes', ax)
%   ax = plot_fT3_source_share(..., 'Fig4ColorCoding', true, 'Fig4DataPath', p)
%
% Optional Name-Value Pairs:
%   'Bounds'          - config_filtering_bounds() structure (default: that)
%   'ParentAxes'      - Axes to draw into (default: new figure)
%   'Fig4ColorCoding' - Stack blue/green by the Figure 4 fT4B range (default:
%                       false: every bar blue, as in Figure 4 itself)
%   'Fig4DataPath'    - Figure 4 data for that range
%                       (default: 'data/paper/figure_4_simulation.mat')
%   'ConversionLabel' - What conversion is called on the axis: 'IC'
%                       (Figures 4, 5) or 'IC + EC' (Figure 6). Default 'IC'.
%   'ShowDNSAxis'     - Add a top axis reading the same bars as the share
%                       made by DNS, 100% to 0% (default: true)
%
% Used by: generate_figure_4 (C), generate_figure_5 (D), generate_figure_6 (D)
%
% See also: compute_fT3_source_contributions, plot_fT4_phase_by_fT3_source

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Fig4ColorCoding', false, @islogical);
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'ConversionLabel', 'IC', @ischar);
addParameter(p, 'ShowDNSAxis', true, @islogical);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
src = compute_fT3_source_contributions(results, bounds);
x = src.conv_share;
if p.Results.Fig4ColorCoding
    [t4min, t4max] = load_figure4_t4_range(p.Results.Fig4DataPath, bounds);
    blue = src.fT4B_h >= t4min/15 & src.fT4B_h <= t4max/15;
else
    blue = true(size(x));
end
conv_led = x > 0.5;
fprintf('fT3 source share: %d points, conversion-led %.1f%% (%.0f%% green), DNS-led %.1f%% (%.0f%% green)\n', ...
    numel(x), 100*mean(conv_led), 100*mean(~blue(conv_led)), 100*mean(~conv_led), 100*mean(~blue(~conv_led)));

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
edges = 0:0.05:1;
counts = [histcounts(x(blue), edges); histcounts(x(~blue), edges)]';
b = bar(ax, edges(1:end-1) + 0.025, counts, 1, 'stacked', 'EdgeColor', v.colors.labels, 'LineWidth', v.line_width, 'FaceAlpha', 0.6);
b(1).FaceColor = v.colors.fig4_within; b(2).FaceColor = v.colors.fig4_outside;
% Headroom for the one-line group labels
ymax = 1.3 * max(sum(counts, 2));
plot(ax, [0.5 0.5], [0 ymax], '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
ylim(ax, [0 ymax]);

conv_name = p.Results.ConversionLabel;
% Named after the axis label: 'IC-led' (Figure 5), 'IC + EC-led' (Figure 6;
% since 2026-11-19, as 'Conversion-led' ran into the 50% line).
conv_led_name = [conv_name '-led'];
% Names only, no shares (since 2026-11-19): the histogram itself shows the split.
% Anchored to the panel's inner edges so they never spill past the box,
% however narrow the panel (Figure 6D is one-third width).
text(ax, 0.03, 0.97*ymax, 'DNS-led', 'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'top', 'FontSize', v.font.tick_size, 'FontName', v.font.family);
text(ax, 0.97, 0.97*ymax, conv_led_name, 'HorizontalAlignment', 'right', ...
    'VerticalAlignment', 'top', 'FontSize', v.font.tick_size, 'FontName', v.font.family);

xlim(ax, [0 1]); ax.XTick = 0:0.25:1; ax.XTickLabel = {'0', '25', '50', '75', '100'};
xlabel(ax, sprintf('{\\itfT3} rhythm from %s (%%)', conv_name), 'FontSize', v.font.label_size, ...
    'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, 'Count', 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
style_count_axes(ax, v);
if p.Results.ShowDNSAxis, add_dns_axis(ax, v); end
end

function add_dns_axis(ax, v)
% The two shares sum to 100%, so the DNS share is the bottom axis reversed.
% A transparent overlay axes carries it on top; inside a tiledlayout it
% takes the same tile so the layout makes room for its label.
parent = ax.Parent;
if isa(parent, 'matlab.graphics.layout.TiledChartLayout')
    ax2 = axes(parent); ax2.Layout = ax.Layout;
else
    ax2 = axes(parent, 'Units', ax.Units, 'Position', ax.Position);
    setappdata(ax2, 'PositionLink', linkprop([ax ax2], 'Position'));
end
% Tagged so code that counts a figure's panels can skip it
set(ax2, 'Tag', 'fT3ShareDNSAxis', 'Color', 'none', 'XAxisLocation', 'top', 'YAxisLocation', 'right', 'YTick', [], ...
    'XLim', [0 1], 'XTick', 0:0.25:1, 'XTickLabel', {'100', '75', '50', '25', '0'}, ...
    'FontSize', v.font.tick_size, 'FontName', v.font.family, 'LineWidth', v.line_width, ...
    'XColor', v.colors.labels, 'YColor', v.colors.labels, 'Box', 'off', 'HitTest', 'off', ...
    'PickableParts', 'none');
xlabel(ax2, '{\itfT3} rhythm from DNS (%)', 'FontSize', v.font.label_size, ...
    'FontName', v.font.family, 'Color', v.colors.labels);
ax.Box = 'off';  % the overlay draws the top edge; ax keeps the bottom and left
set(ax, 'XAxisLocation', 'bottom');
end

function style_count_axes(ax, v)
% Same finish as plot_phase_histograms: global fonts, black axes, no grid,
% no "0" on the count axis.
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family;
ax.LineWidth = v.line_width; ax.XColor = v.colors.labels; ax.YColor = v.colors.labels;

yt = ax.YTick; lab = arrayfun(@num2str, yt, 'UniformOutput', false); lab(yt == 0) = {''};
ax.YTick = yt; ax.YTickMode = 'manual'; ax.YTickLabel = lab; ax.YTickLabelMode = 'manual';
box(ax, 'on'); grid(ax, 'off');
end
