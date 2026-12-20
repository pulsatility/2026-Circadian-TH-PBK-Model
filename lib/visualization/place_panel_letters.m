function letters = place_panel_letters(fig, panels, cfg, varargin)
% PLACE_PANEL_LETTERS Draw bold panel letters by ONE rule, for every figure.
%
% THE RULE (since 2026-12-04). Each letter sits just ABOVE the top-left corner
% of its panel's outer box -- the box around everything the panel draws: plot
% area, tick labels, axis labels, title, a top axis, a colorbar. Letters of
% panels in the same row share one height (the highest), and letters of
% panels in the same column share one x (the leftmost). This is the
% convention journals' artwork guides describe (letter at the panel's
% top-left, aligned across the figure), and it keeps every letter off the
% data. Letters are 10 pt bold.
%
% WHY ONE FUNCTION. Each generator used to place its own letters with its own
% hand-tuned offsets, anchored to different things: the axes Position box,
% the drawn plot box, a fixed inch grid (Figures 10/S4/S5, where letters
% drifted 0.04 -> 0.20 in above their panels going down the page), the box's
% top or its bottom. That is why some letters read too high and others too
% low. Here the offset is measured from what is actually drawn, so a letter
% lands in the same place relative to its panel whatever the panel holds.
%
% HOW THE OUTER BOX IS MEASURED. TightInset cannot be trusted for this: on an
% axes with a fixed aspect ratio (square panels), the drawn box is smaller
% than Position and TightInset reports 0 even though the y label sits well
% outside the drawn box. So for Cartesian axes the box is built from the
% drawn plot box plus the measured extents of the y label, the y tick labels,
% the title and a top-side x label. Polar and 3-D axes, which fill their
% Position, use Position + TightInset. Colorbars and legends use their
% Position. Any axes overlaid exactly on a panel axes (Figure 5/6 C's top DNS
% axis) is found and included automatically.
%
% Syntax:
%   place_panel_letters(fig, panels, cfg)
%   place_panel_letters(fig, panels, cfg, 'Gap', 0.03, 'RowTol', 0.3)
%
% Inputs:
%   panels - N x 2 cell: {letter, handles}. handles is an array (or cell) of
%            axes / polaraxes / colorbar / legend / tiledlayout handles that
%            make up the panel; a tiledlayout contributes all its axes.
%
% Options:
%   'Gap'    - inches between the panel's outer top and the letter's bottom
%              (default 0.03)
%   'RowTol' - inches; panels whose outer tops differ by less are one row
%              (default 0.30). 'ColTol' likewise for outer lefts (0.80: a polar
%              or square panel sits inset in its column; columns are >= 2.3 in
%              apart).
%
% Output:
%   letters - handles of the textbox annotations (Tag 'panel_letter')
%
% Must run after the layout is final and after apply_figure_typography.
%
% See also: apply_figure_typography, save_figure_composite

p = inputParser;
addParameter(p, 'Gap', 0.03, @isnumeric);
addParameter(p, 'RowTol', 0.30, @isnumeric);
addParameter(p, 'ColTol', 0.80, @isnumeric);
addParameter(p, 'Verbose', false, @islogical);
parse(p, varargin{:});

drawnow;
set(fig, 'Units', 'inches');
fpos = get(fig, 'Position');  W = fpos(3);  H = fpos(4);
ppi  = get(groot, 'ScreenPixelsPerInch');
fpix = getpixelposition(fig);
s    = W / fpix(3);                       % inches per figure pixel

all_axes = findall(fig, 'Type', 'axes');
n = size(panels, 1);
box = zeros(n, 2);                        % [outer left, outer top], inches
for k = 1:n
    hs = expand_handles(panels{k, 2});
    hs = add_overlays(hs, all_axes);
    L = inf; T = -inf;
    for h = hs(:).'
        [l, t] = outer_left_top(h, s);
        if p.Results.Verbose
            fprintf('  %s %-12s left %.2f top %.2f\n', panels{k, 1}, class(h), l, t);
        end
        L = min(L, l); T = max(T, t);
    end
    box(k, :) = [L, T];
end

% Row / column alignment: chain panels whose tops (lefts) are within tolerance
x = box(:, 1);  y = box(:, 2);
x = snap(x, p.Results.ColTol, @min);
y = snap(y, p.Results.RowTol, @max);

fs  = cfg.visualization.font.panel_letter_size;
gap = p.Results.Gap;
letters = gobjects(n, 1);
for k = 1:n
    bottom = y(k) + gap;
    hgt = 1.15 * fs / 72;                 % textbox height for one bold line
    if bottom + hgt > H - 0.01
        warning('place_panel_letters:noRoom', ...
            ['Letter %s needs %.2f in more headroom than the figure has; ' ...
             'it was pushed down and may touch its panel. Add top padding.'], ...
            panels{k, 1}, bottom + hgt - (H - 0.01));
        bottom = H - 0.01 - hgt;
    end
    left = max(x(k), 0.01);
    letters(k) = annotation(fig, 'textbox', ...
        [left / W, bottom / H, 0.3 / W, hgt / H], ...
        'String', panels{k, 1}, 'Tag', 'panel_letter', ...
        'FontName', cfg.visualization.font.family, 'FontSize', fs, ...
        'FontWeight', 'bold', 'Color', [0 0 0], 'EdgeColor', 'none', ...
        'FitBoxToText', 'off', 'Margin', 0, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
end
end

%% ------------------------------------------------------------------------
function hs = expand_handles(h)
if iscell(h), h = [h{:}]; end
hs = gobjects(0);
for g = h(:).'
    if isa(g, 'matlab.graphics.layout.TiledChartLayout')
        hs = [hs; findall(g, 'Type', 'axes'); findall(g, 'Type', 'polaraxes'); ...
              findall(g, 'Type', 'colorbar'); findall(g, 'Type', 'legend')]; %#ok<AGROW>
    else
        hs = [hs; g]; %#ok<AGROW>
    end
end
end

function hs = add_overlays(hs, all_axes)
% An axes drawn exactly over a panel axes (a second x axis on top) belongs to it.
for a = all_axes(:).'
    if any(hs == a), continue; end
    pa = figure_position(a, 1);
    for h = hs(:).'
        if ~isa(h, 'matlab.graphics.axis.Axes'), continue; end
        ph = figure_position(h, 1);
        if max(abs(pa - ph)) < 0.02, hs = [hs; a]; break; end %#ok<AGROW>
    end
end
end

function pp = figure_position(h, ~)
% Position of h in figure inches. getpixelposition is unusable here: for an
% axes inside a NESTED tiledlayout it returns a wrong box (a 2.6 in axes
% reported 5.4 in wide). An axes' own Position, in inches, is relative to
% the OuterPosition of the tiledlayout holding it -- top-level layouts
% included: Figures 7/8/S2 start their layout 0.85 in up, and ignoring that
% put every letter 0.85 in low. So add each layout's origin on the way up.
u = h.Units; h.Units = 'inches'; pp = h.Position; h.Units = u;
par = h.Parent;
while ~isa(par, 'matlab.ui.Figure')
    if isa(par, 'matlab.graphics.layout.TiledChartLayout')
        u = par.Units; par.Units = 'inches'; op = par.OuterPosition; par.Units = u;
        pp(1:2) = pp(1:2) + op(1:2);
    end
    par = par.Parent;
end
end

function [L, T] = outer_left_top(h, s)
% Outer left and top of one graphics object, in figure inches.
pp = figure_position(h, s);              % [x y w h] inches
if isa(h, 'matlab.graphics.illustration.ColorBar') || ...
   isa(h, 'matlab.graphics.illustration.Legend')
    L = pp(1); T = pp(2) + pp(4); return
end
is_polar = isa(h, 'matlab.graphics.axis.PolarAxes');
is_3d = ~is_polar && ~isequal(round(h.View), [0 90]);
if is_polar || is_3d
    ti = tight_inset_inches(h);
    L = pp(1) - ti(1); T = pp(2) + pp(4) + ti(4); return
end
b = visible_box(h, pp);
L = b(1); T = b(2) + b(4);
fs_in = h.FontSize / 72;
% Top: half a tick label pokes above the box when a y tick sits on the top limit
if strcmp(h.YAxis(1).Visible, 'on') && ~isempty(h.YTickLabel)
    T = max(T, b(2) + b(4) + 0.5 * fs_in);
end
% Left: y tick labels, then the y label. Read the LEFT ruler itself: on a
% yyaxis plot h.YLabel / h.YTickLabel follow whichever side is active.
yl = h.YAxis(1);
left_side = numel(h.YAxis) > 1 || strcmp(h.YAxisLocation, 'left');
if left_side && strcmp(yl.Visible, 'on')
    w = tick_label_width(h, yl.TickLabels);
    if w > 0, L = min(L, b(1) - w - 0.06); end
    L = min(L, text_left(yl.Label, b));
end
T = max(T, text_top(h.Title, b));
if strcmp(h.XAxisLocation, 'top')
    T = max(T, text_top(h.XLabel, b));
    T = max(T, b(2) + b(4) + 1.6 * fs_in);   % tick labels even without a label
end
end

function ti = tight_inset_inches(h)
u = h.Units;
h.Units = 'inches';  ti = h.TightInset;  h.Units = u;
if any(~isfinite(ti)), ti = zeros(1, 4); end
end

function b = visible_box(h, pp)
% Drawn plot box inside Position when the aspect ratio is fixed.
if strcmp(h.PlotBoxAspectRatioMode, 'auto') && strcmp(h.DataAspectRatioMode, 'auto')
    b = pp; return
end
r = h.PlotBoxAspectRatio(1) / h.PlotBoxAspectRatio(2);
b = pp;
if pp(3) / pp(4) > r
    w = pp(4) * r; b(1) = pp(1) + (pp(3) - w) / 2; b(3) = w;
else
    hh = pp(3) / r; b(2) = pp(2) + (pp(4) - hh) / 2; b(4) = hh;
end
end

function L = text_left(t, b)
L = inf;
if isempty(t.String) || strcmp(t.Visible, 'off'), return; end
u = t.Units; t.Units = 'normalized'; e = t.Extent; t.Units = u;
L = b(1) + e(1) * b(3);
end

function T = text_top(t, b)
T = -inf;
if isempty(t.String) || strcmp(t.Visible, 'off'), return; end
u = t.Units; t.Units = 'normalized'; e = t.Extent; t.Units = u;
T = b(2) + (e(2) + e(4)) * b(4);
end

function w = tick_label_width(h, labs)
% Widest y tick label, in inches, measured with a throwaway text object.
w = 0;
if isempty(labs), return; end
if ischar(labs), labs = cellstr(labs); end
t = text(h, 0, 0, '', 'Units', 'inches', 'FontName', h.FontName, ...
    'FontSize', h.FontSize, 'Interpreter', h.TickLabelInterpreter, 'Visible', 'off');
for i = 1:numel(labs)
    if isempty(strtrim(labs{i})), continue; end
    t.String = labs{i};
    e = t.Extent;  w = max(w, e(3));
end
delete(t);
end

function v = snap(v, tol, f)
% Group values that chain within tol, give each group f(group).
[sv, idx] = sort(v);
g = [1; cumsum(diff(sv) > tol) + 1];
for k = unique(g).'
    members = idx(g == k);
    v(members) = f(v(members));
end
end
