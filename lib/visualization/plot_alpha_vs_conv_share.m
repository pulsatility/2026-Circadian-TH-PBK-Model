function ax = plot_alpha_vs_conv_share(results, varargin)
% PLOT_ALPHA_VS_CONV_SHARE Scatter: share of the fT3 rhythm made by
% conversion against conversion's phase relative to DNS
%
% The timing half of the story the share panels leave out: conversion can
% make the fT3 rhythm and still leave fT4B inside the Figure 4 range if its
% phase sits where DNS's does. x = alpha (conversion, T3 perspective) minus
% alpha (T4 DNS), wrapped to +/-12 h. With both IC and EC on, alpha (IC + EC)
% is their circular mean, each weighted by the size of its fT3 wave.
%
% Syntax:
%   ax = plot_alpha_vs_conv_share(results, 'ParentAxes', ax, 'Fig4DataPath', p)
%
% Optional Name-Value Pairs:
%   'ConversionLabel' - What conversion is called: 'IC' (Figure 5) or
%                       'IC + EC' (Figure 6, the default)
%   'ShowDNSAxis'     - Add a right axis reading the same points as the share
%                       made by DNS, 0% at the top to 100% at the bottom, as
%                       the share panels' top axis does (default: true;
%                       since 2026-11-19)
%
% Used by: generate_figure_5 (F)
%
% See also: compute_fT3_source_contributions

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'ConversionLabel', 'IC + EC', @ischar);
addParameter(p, 'ShowDNSAxis', true, @islogical);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end

cfg = config_pbk_analysis(); v = cfg.visualization;
src = compute_fT3_source_contributions(results, bounds);
ph = results.inputs.phases;
pick = @(f) reshape(ph.(f)(src.valid), 1, []);
a_conv = pick('alpha_T3_intrathyroidal');
if isfield(ph, 'alpha_T3_RB')
    % IC + EC (since 2026-11-19): circular mean of the two input phases, each
    % weighted by the size of the fT3 wave it makes. Replaces "phase of the
    % bigger one", which flips between IC and EC when they are close in size;
    % the picture is the same. Not the phase of the summed fT3 wave: that
    % carries the model's transport delay and smears the blue band (+3 h).
    a_ec = pick('alpha_T3_RB');
    a_conv = rad2deg(angle(abs(src.IC) .* exp(1i*deg2rad(a_conv)) + ...
                           abs(src.E)  .* exp(1i*deg2rad(a_ec))));
end
d_h = (mod(a_conv - pick('alpha_T4_de_novo_synthesis') + 180, 360) - 180) / 15;
[t4min, t4max] = load_figure4_t4_range(p.Results.Fig4DataPath, bounds);
blue = src.fT4B_h >= t4min/15 & src.fT4B_h <= t4max/15;

ax = p.Results.ParentAxes;
if isempty(ax), ax = axes(figure('Color', 'w')); end
hold(ax, 'on');
scatter(ax, d_h(blue), 100*src.conv_share(blue), 3, v.colors.fig4_within, 'filled', 'MarkerFaceAlpha', 0.3);
scatter(ax, d_h(~blue), 100*src.conv_share(~blue), 3, v.colors.fig4_outside, 'filled', 'MarkerFaceAlpha', 0.3);
plot(ax, [-12 12], [50 50], '--', 'Color', v.colors.boundary, 'LineWidth', v.line_width);
xlim(ax, [-12 12]); ylim(ax, [0 100]);
ax.XTick = -12:6:12; ax.YTick = 0:25:100;
% x label names the conversion: 'IC' (Figure 5) or 'IC + EC' (Figure 6,
% the weighted phase above).
conv_x = p.Results.ConversionLabel;
xlabel(ax, sprintf('\\alpha_{%s} − \\alpha_{DNS} (h)', strrep(conv_x, ' ', '')), 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ylabel(ax, sprintf('{\\itfT3} rhythm from %s (%%)', p.Results.ConversionLabel), ...
    'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
ax.FontSize = v.font.tick_size; ax.FontName = v.font.family; ax.LineWidth = v.line_width;
ax.XColor = v.colors.labels; ax.YColor = v.colors.labels; ax.TickDir = 'in';
ax.XTickLabelRotation = 0;
box(ax, 'on'); grid(ax, 'off');
if p.Results.ShowDNSAxis, add_dns_axis(ax, v); end
end

function add_dns_axis(ax, v)
% The two shares sum to 100%, so the DNS share is the left axis reversed.
% A transparent overlay axes carries it on the right; inside a tiledlayout it
% takes the same tile so the layout makes room for its label.
parent = ax.Parent;
if isa(parent, 'matlab.graphics.layout.TiledChartLayout')
    ax2 = axes(parent); ax2.Layout = ax.Layout;
else
    ax2 = axes(parent, 'Units', ax.Units, 'Position', ax.Position);
    setappdata(ax2, 'PositionLink', linkprop([ax ax2], 'Position'));
end
% Same tag as plot_fT3_source_share's top axis, so panel counts skip it
set(ax2, 'Tag', 'fT3ShareDNSAxis', 'Color', 'none', 'YAxisLocation', 'right', 'XAxisLocation', 'top', 'XTick', [], ...
    'YLim', [0 100], 'YTick', 0:25:100, 'YTickLabel', {'100', '75', '50', '25', '0'}, ...
    'FontSize', v.font.tick_size, 'FontName', v.font.family, 'LineWidth', v.line_width, ...
    'XColor', v.colors.labels, 'YColor', v.colors.labels, 'Box', 'off', 'TickDir', 'in', ...
    'HitTest', 'off', 'PickableParts', 'none');
ylabel(ax2, '{\itfT3} rhythm from DNS (%)', 'FontSize', v.font.label_size, ...
    'FontName', v.font.family, 'Color', v.colors.labels);
end
