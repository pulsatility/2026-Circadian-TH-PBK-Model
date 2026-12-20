function axs = plot_fT4_phase_by_fT3_source(results, varargin)
% PLOT_FT4_PHASE_BY_FT3_SOURCE fT4B phase histograms, one per source of the fT3 rhythm
%
% Splits the admissible points by which process makes the fT3 rhythm and
% draws one fT4B-phase histogram per group, each on its own count axis, with
% the Figure 4 fT4B range dotted. Shows what the fT3 source does to fT4
% timing: when DNS makes fT3, the fT3 window pins fT4 inside the range; when
% conversion makes it on its own timing, fT4 can peak at any hour.
%
% Syntax:
%   axs = plot_fT4_phase_by_fT3_source(results, 'ParentAxes', [ax1 ax2])
%   axs = plot_fT4_phase_by_fT3_source(results, 'ParentAxes', [ax1 ax2 ax3])
%
% Two axes: DNS-led vs conversion-led (fair-split share above 1/2).
% Three axes: biggest single source, DNS / IC / EC (Figure 6).
%
% Optional Name-Value Pairs:
%   'Bounds'       - config_filtering_bounds() structure (default: that)
%   'ParentAxes'   - 2 or 3 stacked axes, top to bottom (required)
%   'Fig4DataPath' - Figure 4 data for the dotted fT4B range
%
% Used by: generate_figure_5 (E), generate_figure_6 (F)
%
% See also: compute_fT3_source_contributions, plot_fT3_source_share

p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'ParentAxes', [], @(x) ismember(numel(x), [2 3]) && all(isgraphics(x, 'axes')));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
parse(p, results, varargin{:});
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end
axs = p.Results.ParentAxes;

cfg = config_pbk_analysis(); v = cfg.visualization; sc = v.colors.source;
src = compute_fT3_source_contributions(results, bounds);
[t4min, t4max] = load_figure4_t4_range(p.Results.Fig4DataPath, bounds);

if numel(axs) == 2
    led = src.conv_share > 0.5;
    groups = {~led, sc.DNS, 'DNS-led'; led, sc.IC, 'IC-led'};
else
    % Same "-led" names as the two-panel (Figure 5) labels; they fit in the
    % top-right corner above the bars.
    groups = {src.biggest == 1, sc.DNS, 'DNS-led'; ...
              src.biggest == 2, sc.IC,  'IC-led'; ...
              src.biggest == 3, sc.EC,  'EC-led'};
end

edges = linspace(-13, 13, 27);       % same 1-h bins as plot_phase_histograms
for g = 1:numel(axs)
    ax = axs(g); hold(ax, 'on');
    m = groups{g, 1};
    histogram(ax, src.fT4B_h(m), edges, 'FaceColor', groups{g, 2}, ...
        'EdgeColor', v.colors.labels, 'LineWidth', v.line_width, 'FaceAlpha', 0.6);
    ymax = 1.5 * max(histcounts(src.fT4B_h(m), edges));   % label sits above the bars
    ylim(ax, [0 ymax]);
    % Plain lines rather than xline: xline always renders above text.
    for x = [t4min t4max] / 15
        plot(ax, [x x], [0 ymax], ':', 'Color', v.colors.labels, 'LineWidth', v.line_width);
    end
    % Right of the dotted range: 12 h of room, so the label never crosses it.
    % Name only, no share (since 2026-11-19); the share is printed below.
    text(ax, 11.4, 0.93*ymax, groups{g, 3}, ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontSize', v.font.tick_size, 'FontName', v.font.family);
    fprintf('fT4B by fT3 source: %s %.1f%% of points, %.0f%% inside the Fig 4 range\n', groups{g, 3}, ...
        100*mean(m), 100*mean(src.fT4B_h(m) >= t4min/15 & src.fT4B_h(m) <= t4max/15));

    % Three stacked axes go in a one-third-width tile (Figure 6F): tick
    % every 6 h there so the labels do not run together.
    xlim(ax, [-12 12]); ax.XTick = -12:(3 + 3*(numel(axs) == 3)):12;
    ylabel(ax, 'Count', 'FontSize', v.font.label_size, 'FontName', v.font.family, 'Color', v.colors.labels);
    if g == numel(axs)
        xlabel(ax, '{\itfT4} phase (h)', 'FontSize', v.font.label_size, 'FontName', v.font.family, ...
            'Color', v.colors.labels);
    else
        ax.XTickLabel = {};
    end
    ax.FontSize = v.font.tick_size; ax.FontName = v.font.family;
    ax.LineWidth = v.line_width; ax.XColor = v.colors.labels; ax.YColor = v.colors.labels;
    ax.XTickLabelRotation = 0;
    yt = ax.YTick; lab = arrayfun(@num2str, yt, 'UniformOutput', false); lab(yt == 0) = {''};
    % A lower axes' top label sits on the seam with the axes above it, where
    % it collides with that axes' bottom; blank it (since 2026-12-04).
    if g > 1, lab(yt > 0.9 * ymax) = {''}; end
    ax.YTick = yt; ax.YTickMode = 'manual'; ax.YTickLabel = lab; ax.YTickLabelMode = 'manual';
    box(ax, 'on'); grid(ax, 'off');
end
end
