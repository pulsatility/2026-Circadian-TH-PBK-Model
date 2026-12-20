function fig = generate_figure_2(varargin)
% GENERATE_FIGURE_2 Assemble Figure 2 as ONE composite at the paper width
%
% Builds a single figure containing the 20 individual fT4B/fT3B compass plots
% (one per swept parameter) arranged in a 4x5 grid, grouped and background-
% tinted by parameter category, plus Panel G (the phase-difference vs PAR
% summary scatter) spanning the full width beneath them. Panels are pulled
% from the already-generated per-parameter .fig files (produced by
% build_figure_2_panels) via copyobj -- this function does NOT rerun
% the Bode analysis, it only assembles the existing panels into one composite,
% at the paper width (6.93 in) and a fixed PHYSICAL size so it
% pastes into PowerPoint as one object with zero manual resizing.
%
% Panel layout (4 rows x 5 cols of compass tiles, row-major, group letter
% placed once at each group's first cell; group = parameter category):
%   Row 1: A(IC=QT) A(k24)  A(k26)  B(k20)  B(k22)      A=Conversion, B=De novo synthesis (legend; cfg key "Thyroidal Synthesis")
%   Row 2: C(k32)   C(k33)  C(k34)  C(k35)  F(TBG)      C=Metabolism, F=THBP (col 5, rows 2-4)
%   Row 3: D(k21)   D(k23)  D(k25)  D(k27)  F(TTR)      D=Influx
%   Row 4: E(k28)   E(k29)  E(k30)  E(k31)  F(ALB)      E=Efflux
% Panel G (below, full width): phase-difference vs PAR scatter, copied as-is
% from the existing Figure_2G.fig.
% Above the grid: a white strip holding the fT4B/fT3B arrow color key, drawn
% from config_compass_plot's own arrow colors (see add_arrow_legend).
%
% The old QT parameter (thyroidal T4->T3 conversion) is relabeled "IC"
% (intrathyroidal conversion) in this composite; its underlying panel file is
% still named fT4B_fT3B_QT.fig on disk.
%
% Syntax:
%   fig = generate_figure_2()
%   fig = generate_figure_2('CompassFolder', 'outputs/figure_2_compass')
%   fig = generate_figure_2('OutputFolder', 'my_outputs')
%
% Optional Name-Value Pairs:
%   'CompassFolder' - Folder containing the per-parameter .fig files and
%                      Figure_2G.fig (default: config_pbk_analysis's
%                      cfg.output.main_folder, resolved against the repo root
%                      -- i.e. <repo>/outputs/figure_2_compass)
%   'OutputFolder'  - Output folder (default: 'outputs'); subfolder 'figure_2/'
%                      is created within it
%   'SaveFormat'    - 'fig_png' (default): saves .fig + .png.
%   'CloseFigures'  - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_2/):
%   - Figure_2_combined.fig  (editable MATLAB figure)
%   - Figure_2_combined.png  (600 dpi raster; paste into PowerPoint)
%
% See also: build_figure_2_panels, create_compass_plot, config_pbk_analysis

%% Parse inputs
p = inputParser;
addParameter(p, 'CompassFolder', '', @ischar);
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, varargin{:});

%% Load global config (publication sizing / fonts / category colors)
cfg = config_pbk_analysis();

compass_folder = p.Results.CompassFolder;
if isempty(compass_folder)
    compass_folder = cfg.output.main_folder;
end
% A relative CompassFolder resolves against the REPO ROOT, not pwd -- the same
% rule as OutputFolder below. This branch used fullfile(pwd, ...), so passing a
% relative folder found the compass plots only when run from the repo root.
compass_folder = resolve_output_folder(compass_folder);
compartment_folder = fullfile(compass_folder, 'fT4B_fT3B');

%% Create output folder (just-in-time, mirror generate_figure_4)
output_folder = p.Results.OutputFolder;
% Relative folders resolve against the REPO ROOT, not pwd -- see
% resolve_output_folder. Absolute paths from a caller pass through.
output_folder = resolve_output_folder(output_folder);
if ~exist(output_folder, 'dir')
    fprintf('Creating output folder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create output folder: %s\nError: %s', output_folder, msg);
    end
end
output_folder = fullfile(output_folder, 'figure_2');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Category colors (order matches config_pbk_analysis.m's categories list)
category_names  = cfg.parameters.categories;   % {THBP, Metabolism, Conversion, Thyroidal Synthesis, Influx, Efflux}
category_colors = cfg.parameters.colors;       % Nx3 RGB, same order
category_color_map = containers.Map(category_names, num2cell(category_colors, 2));

%% Grid definition: 4 rows x 5 cols. Each cell: {param filename stem, letter, category}
% Letter is drawn once, at the FIRST cell (row-major) where it appears.
grid_rows = 4;
grid_cols = 5;
tiles = { ...
    'QT',  'A', 'Conversion';           'k24', 'A', 'Conversion';           'k26', 'A', 'Conversion';           'k20', 'B', 'Thyroidal Synthesis'; 'k22', 'B', 'Thyroidal Synthesis'; ...
    'k32', 'C', 'Metabolism';           'k33', 'C', 'Metabolism';           'k34', 'C', 'Metabolism';           'k35', 'C', 'Metabolism';             'TBGtot', 'F', 'THBP'; ...
    'k21', 'D', 'Influx';               'k23', 'D', 'Influx';               'k25', 'D', 'Influx';               'k27', 'D', 'Influx';                 'TTRtot', 'F', 'THBP'; ...
    'k28', 'E', 'Efflux';               'k29', 'E', 'Efflux';               'k30', 'E', 'Efflux';               'k31', 'E', 'Efflux';                 'ALBtot', 'F', 'THBP' ...
};
% Display label shown bottom-left inside each compass tile (a3/QT -> IC).
display_labels = containers.Map( ...
    {'QT', 'k24', 'k26', 'k20', 'k22', 'k32', 'k33', 'k34', 'k35', 'TBGtot', ...
     'k21', 'k23', 'k25', 'k27', 'TTRtot', 'k28', 'k29', 'k30', 'k31', 'ALBtot'}, ...
    {'IC', 'k24', 'k26', 'k20', 'k22', 'k32', 'k33', 'k34', 'k35', 'TBG', ...
     'k21', 'k23', 'k25', 'k27', 'TTR', 'k28', 'k29', 'k30', 'k31', 'ALB'});

%% Create ONE figure at the paper width (6.93 in), laid out in INCHES
% The figure fits the 8.75 in maximum (it was 7.09 x
% 10.0 in). The compass cells stay square (width / 5 = 1.39 in) -- each
% compass forces a 1:1 data aspect, so a non-square cell only adds dead
% space -- and Panel G takes what is left: ~2.35 in of plot height (was
% ~3.3 in). A white strip across the top holds the fT4B / fT3B arrow key.
fig_height_in = 8.70;
legend_strip_height_in = 0.25;   % fT4B / fT3B arrow key, above the grid
g_bottom_in   = 0.45;            % G's x tick labels and x label
g_top_gap_in  = 0.14;            % G's top tick-label overhang (its letter sits beside G, not above)
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 4x5 grid of EXPLICIT-POSITION axes for the compass tiles, edge to edge
% across the full width, directly under the arrow-key strip.
%
% NOT a tiledlayout: tiledlayout-managed axes can re-solve their own tile
% geometry differently depending on render context (this composite's
% compass circles rendered visibly smaller when the saved .fig was reopened
% than when first generated). A plain grid of axes with a FIXED numeric
% [x y w h], computed once from this rectangle, cannot be re-solved.
cell_in = fig_width_in / grid_cols;
grid_height_in = grid_rows * cell_in;
grid_bottom_in = fig_height_in - legend_strip_height_in - grid_height_in;
grid_rect = [0, grid_bottom_in / fig_height_in, 1, grid_height_in / fig_height_in];
g_height_in = grid_bottom_in - g_top_gap_in - g_bottom_in;
g_position = [0.110, g_bottom_in / fig_height_in, 0.865, g_height_in / fig_height_in];

%% Group definitions: spans used for the group letter placement below (the
% per-tile background fill itself is added in the tile loop, one cell at a
% time, via add_group_background -- see that function for why it's a plain
% axes+patch per tile rather than one rectangle per multi-cell group span).
group_spans = struct( ...
    'A', [1 1 1 3], ...   % [row_start col_start row_span col_span]
    'B', [1 4 1 2], ...
    'C', [2 1 1 4], ...
    'D', [3 1 1 4], ...
    'E', [4 1 1 4], ...
    'F', [2 5 3 1] ...
);
group_letters = fieldnames(group_spans);

%% Compass tiles: copy each pre-generated panel's axes content into a tile
% Each tile also gets a FULL-CELL background rectangle (annotation, drawn
% before/behind the axes) at the tile's exact grid geometry: the compass axes
% itself shrinks inside its cell to preserve a 1:1 data aspect ratio (a
% circular compass in a cell whose XLim/YLim aren't square), so its own
% ax.Color fill doesn't reach the cell edges -- relying on ax.Color alone
% (as originally tried) left thin white seams between neighboring tiles/
% columns, most visible at the column-4/column-5 (F) boundary.
fprintf('\nCopying Figure 2 compass panels into composite tiles...\n');
for idx = 1:numel(tiles(:,1))
    param_stem = tiles{idx, 1};
    category = tiles{idx, 3};
    tint = 0.5 * category_color_map(category) + 0.5 * [1 1 1];   % 50% shade over white
    tile_row = ceil(idx / grid_cols);
    tile_col = idx - (tile_row - 1) * grid_cols;
    add_group_background(fig, grid_rect, tile_row, tile_col, 1, 1, grid_rows, grid_cols, tint);
    ax_new = axes('Parent', fig, 'Units', 'normalized', ...
        'Position', cell_rect(grid_rect, tile_row, tile_col, 1, 1, grid_rows, grid_cols));
    src_path = fullfile(compartment_folder, sprintf('fT4B_fT3B_%s.fig', param_stem));
    show_ratio_labels = (idx == 1);   % ratio scale (0.1/1/10/100) is identical across all 20 panels -- show it once, on the first tile, instead of repeating it 20x
    copy_compass_panel(src_path, ax_new, display_labels(param_stem), cfg, tint, show_ratio_labels);
end

%% Arrow legend: fT4B / fT3B key in the reserved white strip along the top
fprintf('\nAdding Figure 2 arrow legend...\n');
add_arrow_legend(fig, grid_rect, legend_strip_height_in / fig_height_in, cfg);

%% Group letters (one per group, at the group's first cell)
fprintf('\nAdding Figure 2 group letters...\n');
for gi = 1:numel(group_letters)
    letter = group_letters{gi};
    span = group_spans.(letter);
    add_group_label(fig, grid_rect, span(1), span(2), grid_rows, grid_cols, letter, cfg);
end

%% Panel G: phase-difference vs PAR summary scatter (copied as-is)
% Position is frozen above (g_position) -- not touched in this pass.
fprintf('\nCopying Figure 2 panel G (summary scatter)...\n');
axG = copy_panel_g(fullfile(compass_folder, 'Figure_2G.fig'), fig, g_position, cfg);
apply_figure_typography(fig, cfg);   % before G's letter, which measures G's labels
add_axes_letter(fig, axG, 'G', cfg);

%% Save the combined figure (.fig + .png + .tif)
filepath = fullfile(output_folder, 'Figure_2_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 2 combined (4x5 compass grid + summary scatter) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function copy_compass_panel(src_path, ax_new, label_str, cfg, tint, show_ratio_labels)
% COPY_COMPASS_PANEL Copy a saved compass plot's drawn content (arrows, grid
% circles/spokes, hour labels, ratio labels) into ax_new, rescaled for the
% composite's small tile size, with the tile background set to a solid
% pre-blended tint (category color at 50% over white).
%
% allchild() (not .Children) is required here: compass()'s hour-angle labels
% are created with HandleVisibility off, so they don't appear in ax.Children,
% but allchild() (like findall) ignores HandleVisibility and returns them too.
% Skipping this would silently drop every hour label ("0h", "2h", ...) on copy.
if ~isfile(src_path)
    error('generate_figure_2:missingPanel', 'Compass panel not found: %s\nRun build_figure_2_panels first to generate the individual panels.', src_path);
end
src_fig = openfig(src_path, 'invisible');
src_ax = findall(src_fig, 'Type', 'axes');

kids = allchild(src_ax);
new_kids = copyobj(kids, ax_new);

% Line widths (boundary=5, grid circles=2, arrows=5) were tuned for a
% standalone full-page figure; at a ~0.9 in composite tile they render as
% thick beaded strokes (miter joints on the wide arrow polyline look
% "dashed"). Scale every copied line down for the tile's actual size.
line_scale = compass_tile_line_scale();
for k = new_kids'
    if isa(k, 'matlab.graphics.chart.primitive.Line') || isa(k, 'matlab.graphics.primitive.Line')
        k.LineWidth = max(k.LineWidth * line_scale, cfg.visualization.line_width);
    end
end

% Text objects (hour + ratio labels) come in at their original 36-48 pt sizing
% (meant for a standalone full-page figure); rescale to the SAME tick font
% size used everywhere else in the figure family (cfg.visualization.font.
% tick_size, 8 pt) for consistency, now that the tiles are ~1.4 in (grown
% from the original ~0.9 in this was tuned against).
new_texts = findall(ax_new, 'Type', 'text');
for t = new_texts'
    t.FontSize = cfg.visualization.font.tick_size;
    t.FontName = cfg.visualization.font.family;
end

% create_compass_plot draws its grid circles after the arrows, so the rings cut
% through them. Raise the two arrows above the grid; the labels go on top next.
arrow_colors = config_compass_plot().colors;
is_arrow = @(h) isequal(h.Color, arrow_colors.T4_arrow) || isequal(h.Color, arrow_colors.T3_arrow);
arrows = findall(ax_new, 'Type', 'line');
arrows = arrows(arrayfun(is_arrow, arrows));
if numel(arrows) ~= 2
    error('generate_figure_2:arrowCount', ...
        'Expected 2 arrows in %s, found %d (matched by config_compass_plot colors).', ...
        src_path, numel(arrows));
end
uistack(arrows, 'top');

% In the SOURCE panel, several hour labels sit behind the T3/T4 arrows in
% z-order (allchild() index 1 = frontmost; the arrows are copied at indices
% BEFORE several hour labels, e.g. "10h", so the arrow paints over part of
% the label) -- barely visible at the original full-page size, but obvious
% once the arrows render much thicker/larger in the composite tile. Push
% every text object to the front so labels are always readable over arrows.
for t = new_texts'
    uistack(t, 'top');
end

% Hour labels: the four cardinal hours only (0h, 6h, +/-12h, -6h), since
% 2026-12-04. At a 1.39 in tile all twelve labels at 8 pt ran into the rim
% and into the tile's parameter label ("-8h" under "k24"); the spokes still
% mark every 2 h. The two horizontal ones are aligned inward from just inside
% the rim, so their width runs toward the centre instead of over the rim.
pm12 = char([177 '12h']);   % matches config_compass_plot's +/-12h string
keep = {'0h', '6h', pm12, '-6h'};
is_ratio = @(t) ismember(strtrim(t.String), {'0.01', '0.1', '1', '10', '100'});
for t = new_texts'
    str = strtrim(t.String);
    if is_ratio(t), continue; end
    if ~ismember(str, keep)
        delete(t);
    elseif strcmp(str, '0h')
        t.Position(1:2) = [5.75 0];  t.HorizontalAlignment = 'right';
    elseif strcmp(str, pm12)
        t.Position(1:2) = [-5.75 0]; t.HorizontalAlignment = 'left';
    end
end

% Ratio (PAR) labels: the scale is identical on all 20 panels, so only the
% first tile (IC) shows it. Rings are at r = 3 + log10(PAR)
% (config_compass_plot): 10^-3 at the centre, one decade per ring, 10^3 at
% the rim. Labels are written 10^x, as the polar panels of Figures 5 and 6
% are. (Until 2026-12-04 they were 0.1/1/10/100 at evenly spaced radii that
% did not match their rings.)
for t = findall(ax_new, 'Type', 'text')'
    if is_ratio(t), delete(t); end
end
if show_ratio_labels
    % Since 2026-12-10: the odd decades only (10^-1, 10^1, on rings r = 2
    % and 4), each centred on the point where its ring crosses the 60 deg
    % (4h) spoke. A thin white halo that follows the glyphs (white copies
    % of the label, nudged in every direction, under the black one) stops
    % the gridlines just short of the numbers; a white text background did
    % that with a box much bigger than the glyphs and blanked the grid.
    % Before that, the even decades (10^-2, 10^0, 10^2): 10^2 has
    % to sit on r = 5, only 0.8 units inside the rim, so whatever the angle it crowded the rim and "6h" (on the 45 deg diagonal, pulled off
    % its ring to clear the rim, the three also read as between rings; and
    % a backing behind 10^2 cut into the rim). The odd rings sit well clear
    % of both, and 10^0 is still easy to find: the unlabelled ring halfway
    % between the two labels. At 60 deg both labels stay in the upper-right
    % quadrant, clear of the 6h spoke and of the IC tile's arrows.
    % 8 pt like every other label: apply_figure_typography sweeps all text
    % to the paper standard afterwards.
    ring_label_angle = 60;   % degrees, measured like the compass (0h = 0)
    halo = 0.16;             % data units (~1.3 pt); 0.14 left a hairline of grid in the 0s
    for e = [-1 1]
        r = 3 + e;           % the ring for 10^e (config_compass_plot)
        x = r * cosd(ring_label_angle);
        y = r * sind(ring_label_angle);
        label_args = {sprintf('10^{%d}', e), ...
            'Interpreter', 'tex', 'FontName', cfg.visualization.font.family, ...
            'FontSize', cfg.visualization.font.tick_size, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle'};
        for a = 0:22.5:337.5
            text(ax_new, x + halo * cosd(a), y + halo * sind(a), ...
                label_args{:}, 'Color', 'w');
        end
        text(ax_new, x, y, label_args{:}, ...
            'Color', cfg.visualization.colors.labels);
    end
end

ax_new.DataAspectRatio = src_ax.DataAspectRatio;
% Use ONE SYMMETRIC limit (same span on X and Y), sized from the compass
% BOUNDARY CIRCLE's true radius (6, cfg.plot.max_lim in config_compass_plot.m)
% -- NOT the source's own asymmetric XLim/YLim (X=[-6,6], Y=[-6.9,6.9], extra
% Y headroom left for a title the composite doesn't use) and NOT padded
% beyond that radius. This makes the circle touch the tile edge exactly at
% its N/S/E/W points, filling the tile as much as a circle in a square ever
% can -- color only shows in the four corner triangles outside the circle.
% Hour labels anchor at r=5.28 (inside the boundary circle) and only their
% rendered glyph width pokes slightly past it -- into the corner space, which
% has more room (a square's corner is ~1.41x farther from center than its
% edge midpoint), so nothing gets clipped by the tile boundary.
lim = max(max(abs(src_ax.XLim)), max(abs(src_ax.YLim)));
ax_new.XLim = [-lim, lim];
ax_new.YLim = [-lim, lim];

% Solid pre-blended tint fill (backs up the full-cell background rectangle
% drawn behind this tile by add_group_background, in case the axes box
% doesn't exactly align with it), box/ticks/rulers hidden individually rather
% than via Visible='off': ax.Color='none' (or any color) with Visible='off'
% renders as OPAQUE BLACK on export with this MATLAB/exportgraphics build
% (confirmed by direct test) instead of showing the intended color -- an
% axes/renderer quirk, not intentional behavior. Visible must stay 'on'.
ax_new.Color = tint;
ax_new.Visible = 'on';
box(ax_new, 'off');
ax_new.XTick = [];
ax_new.YTick = [];
ax_new.XColor = 'none';
ax_new.YColor = 'none';

% Bottom-left parameter label (matches the screenshot convention), placed just
% inside the compass boundary circle. Same 6% inset on every tile except the
% F-column (THBP category: TBG/TTR/ALB) -- those three panels' T3/T4 arrows
% happen to point into the same lower-left area the label sits in, reading as
% crowded even though the label's own anchor position is geometrically
% identical to every other tile; nudged further in for just those three.
xr = diff(ax_new.XLim);
yr = diff(ax_new.YLim);
label_inset = 0.06;
if ismember(label_str, {'TBG', 'TTR', 'ALB'})
    label_inset = 0.02;   % SMALLER inset moves the label further INTO the corner, away from center (where the arrow sits) -- the opposite direction from a naive "give it more room" guess
end
text(ax_new, ax_new.XLim(1) + label_inset*xr, ax_new.YLim(1) + label_inset*yr, label_str, ...
    'FontName', cfg.visualization.font.family, ...
    'FontSize', cfg.visualization.font.title_size, ...
    'FontWeight', 'bold', ...
    'Color', [0 0 0], ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'bottom');

close(src_fig);
end

%% ------------------------------------------------------------------------
function ax_new = copy_panel_g(src_path, dest_fig, position, cfg)
% COPY_PANEL_G Copy the existing Figure_2G scatter (points, gray PAR band,
% legend) into dest_fig at the given [x y w h] normalized position, rescaling
% fonts/axis labels to composite sizing. Returns the new axes handle.
%
% The legend must be copied TOGETHER with its associated axes in one
% copyobj([ax, legend], ...) call (MATLAB errors on copying a legend alone),
% so this builds the panel by copying both at once rather than copying into
% a pre-created placeholder axes.
if ~isfile(src_path)
    error('generate_figure_2:missingPanelG', 'Figure_2G.fig not found: %s\nRun build_figure_2_panels first to generate it.', src_path);
end
src_fig = openfig(src_path, 'invisible');
src_ax = findall(src_fig, 'Type', 'axes');
src_legend = findobj(src_fig, 'Type', 'legend');

if ~isempty(src_legend)
    copies = copyobj([src_ax, src_legend], dest_fig);
    ax_new = copies(1);
    new_legend = copies(2);
else
    ax_new = copyobj(src_ax, dest_fig);
    new_legend = [];
end

ax_new.Units = 'normalized';
ax_new.Position = position;
ax_new.YScale = src_ax.YScale;

% The PAR-band frame comes in at 5 pt (sized for the standalone full-page
% Figure_2G). At panel size that stroke reached the markers sitting just
% outside the band (k-values at PAR ~0.2), so they read as touching it.
% Since 2026-12-04 it uses the figure's standard line width.
for r = findobj(ax_new, 'Type', 'rectangle')'
    r.LineWidth = cfg.visualization.line_width;
    add_diagonal_hatch(ax_new, dest_fig, r.Position, position, cfg);
end

% Scatter points come in at SizeData=576 (from build_figure_2_panels, tuned for
% a standalone full-page figure) -- at composite panel size the category
% dots overlap each other so heavily the plot is unreadable. Shrink them.
scatter_points = findobj(ax_new, 'Type', 'scatter');
for sc = scatter_points'
    sc.SizeData = 120;
end

% Since 2026-12-18: phase differences wrapped into [-12, 12) h (older
% Figure_2G.fig files carry raw 18-25.5 h values that fell off the axis),
% and processes that land on the same spot drawn as one split circle.
wrap_panel_g_phase_difference(scatter_points);
draw_split_circles(ax_new, scatter_points, cfg);

ax_new.FontName = cfg.visualization.font.family;
ax_new.FontSize = cfg.visualization.font.tick_size;
ax_new.XLabel.FontName = cfg.visualization.font.family;
ax_new.XLabel.FontSize = cfg.visualization.font.label_size;
ax_new.YLabel.FontName = cfg.visualization.font.family;
ax_new.YLabel.FontSize = cfg.visualization.font.label_size;
ax_new.LineWidth = cfg.visualization.line_width;
ax_new.XColor = cfg.visualization.colors.labels;
ax_new.YColor = cfg.visualization.colors.labels;
box(ax_new, 'on');
grid(ax_new, 'off');

if ~isempty(new_legend)
    % The legend's marker glyphs are full-size (MarkerSize=24, tuned for the
    % standalone full-page Figure_2G) dummy Line objects, NOT controlled by
    % ItemTokenSize -- that only sets the token's line length. Size them to
    % MATCH the actual scatter points' rendered size: scatter() SizeData=120
    % is marker AREA in points^2, while Line MarkerSize is DIAMETER in
    % points, so the equivalent diameter is 2*sqrt(area/pi) =~ 12.4.
    legend_marker_size = 2 * sqrt(120 / pi);
    for lc = new_legend.PlotChildren'
        lc.MarkerSize = legend_marker_size;
    end
    % Sentence case, as every other label in the paper's figures
    % ("Thyroidal Synthesis" -> "Thyroidal synthesis"); acronyms stay.
    new_legend.String = regexprep(new_legend.String, '(?<=\w )([A-Z])(?=[a-z])', '${lower($1)}');
    % Display name only (the cfg category key stays 'Thyroidal Synthesis',
    % which colour lookups use): the manuscript calls k20/k22 "de novo
    % synthesis (DNS)". Upright, not italic (since 2026-12-05): MATLAB's tex
    % interpreter indents italic text by ~1 pt, so "{\itDe novo}" sat visibly
    % further from its marker than the other five entries.
    new_legend.Interpreter = 'tex';
    new_legend.String = strrep(new_legend.String, 'Thyroidal synthesis', 'De novo synthesis');
    new_legend.FontName = cfg.visualization.font.family;
    new_legend.FontSize = cfg.visualization.font.tick_size;
    new_legend.EdgeColor = cfg.visualization.colors.labels;
    new_legend.LineWidth = cfg.visualization.line_width;
    new_legend.ItemTokenSize = [16, 16];
    % Panel G is short and wide (0.775 x 0.190 normalized), too short for the
    % 6 category entries to stack in one column at readable size -- lay them
    % out 3 columns x 2 rows so the box fits well inside the panel's height.
    new_legend.NumColumns = 3;
    % Font/token/column changes above do NOT auto-shrink Position.Height (it
    % stays frozen at the COPIED-FROM figure's original value, confirmed by
    % direct test -- width recomputes but height doesn't, even after
    % drawnow). Reassigning Location forces MATLAB to fully recompute the
    % legend box from its current content/font/columns, height included.
    new_legend.Location = 'northwest';
    new_legend.Units = 'normalized';
    drawnow;
    % Legends have NO row-spacing property, and ItemTokenSize's vertical
    % component does NOT affect row pitch or Position height either
    % (confirmed by direct test -- only ItemTokenSize(1)/width changed
    % Position; height was identical at [16 16] and [16 60]). The only lever
    % that actually redistributes row spacing is manually growing the
    % legend's own Position height beyond MATLAB's auto-computed size: the
    % two rows re-flow to fill the taller box instead of leaving dead space
    % at the bottom (also confirmed by direct test), which is what finally
    % separates the two marker rows that were rendering close enough to touch.
    row_gap_extra = 0.012;   % extra fraction of PANEL G's height, split across the box
    new_legend.Position(4) = new_legend.Position(4) + row_gap_extra;
    new_legend.Position(1:2) = [position(1) + 0.010, position(2) + position(4) - new_legend.Position(4) - 0.010];
end

close(src_fig);
end

%% ------------------------------------------------------------------------
function wrap_panel_g_phase_difference(scatter_points)
% WRAP_PANEL_G_PHASE_DIFFERENCE Bring each fT4-fT3 phase difference into
% [-12, 12) h. A difference of 25.5 h is the same time of day as 1.5 h; the
% raw subtraction left RB T4 influx/efflux and Liver T4 influx off the axis.
% Plain modulo, not PHASE_MOD: this must not fold antiphase onto in-phase.
for sc = scatter_points'
    sc.XData = mod(sc.XData + 12, 24) - 12;
end
end

%% ------------------------------------------------------------------------
function draw_split_circles(ax, scatter_points, cfg)
% DRAW_SPLIT_CIRCLES Where processes of DIFFERENT categories produce the same
% phase difference and PAR (e.g. a process's influx and efflux), their dots
% sit exactly on top of each other and only the last-drawn colour shows.
% Replace each such stack with one circle divided into equal wedges, one per
% category, in legend order clockwise from 12 o'clock. Stacks of a single
% category (TBG/TTR/ALB, all THBP) stay ordinary dots.
%
% Dots count as stacked when their centres are within half a marker
% diameter on the page. Wedges are patches in data units, sized from the
% axes' physical size so the circle is round on the log axis and matches the
% dots' diameter (scatter SizeData is the marker's squared width in points).
if isempty(scatter_points), return; end
categories = cfg.parameters.colors;            % legend order
diam_pt = sqrt(scatter_points(1).SizeData);
edge_w = max(scatter_points(1).LineWidth, cfg.visualization.line_width);

old_units = ax.Units; ax.Units = 'points'; box_pt = ax.Position(3:4); ax.Units = old_units;
xl = ax.XLim; yl = log10(ax.YLim);
to_pt = @(x, y) [(x - xl(1)) / diff(xl) * box_pt(1), (log10(y) - yl(1)) / diff(yl) * box_pt(2)];

n = numel(scatter_points);
pt = zeros(n, 2); col = zeros(n, 3);
for i = 1:n
    pt(i,:) = to_pt(scatter_points(i).XData, scatter_points(i).YData);
    col(i,:) = scatter_points(i).CData(1,:);
end

% Single-linkage clusters at half a diameter.
group = 1:n;
for i = 1:n
    for j = i+1:n
        if norm(pt(i,:) - pt(j,:)) < diam_pt / 2
            group(group == group(j)) = group(i);
        end
    end
end

hold(ax, 'on');
r = diam_pt / 2;
for gid = unique(group)
    members = find(group == gid);
    [~, cat_idx] = ismember(round(col(members,:), 3), round(categories, 3), 'rows');
    wedge_cats = unique(cat_idx(cat_idx > 0))';
    if numel(wedge_cats) < 2, continue; end
    centre = mean(pt(members,:), 1);
    to_data = @(p) deal(xl(1) + p(:,1) / box_pt(1) * diff(xl), ...
                        10.^(yl(1) + p(:,2) / box_pt(2) * diff(yl)));
    m = numel(wedge_cats);
    for w = 1:m
        t = linspace(90 - 360*(w-1)/m, 90 - 360*w/m, 40)';
        [xd, yd] = to_data([centre; centre + r * [cosd(t) sind(t)]]);
        patch(ax, xd, yd, categories(wedge_cats(w),:), 'EdgeColor', 'none', ...
            'Tag', 'split_circle_wedge', 'HandleVisibility', 'off');
    end
    t = linspace(0, 360, 120)';
    [xd, yd] = to_data(centre + r * [cosd(t) sind(t)]);
    patch(ax, xd, yd, 'w', 'FaceColor', 'none', 'EdgeColor', 'k', 'LineWidth', edge_w, ...
        'Tag', 'split_circle_outline', 'HandleVisibility', 'off', 'UserData', wedge_cats);
    delete(scatter_points(members));
end
end

%% ------------------------------------------------------------------------
function scale = compass_tile_line_scale()
% COMPASS_TILE_LINE_SCALE Factor every line copied out of a full-page compass
% panel is shrunk by to suit a composite tile (see copy_compass_panel for why).
% Shared with add_arrow_legend so the legend's arrow stroke is derived from
% the same number as the arrows it stands for, instead of being a separate
% constant that could drift out of step with them.
scale = 0.35;
end

%% ------------------------------------------------------------------------
function r = cell_rect(grid_rect, row_start, col_start, row_span, col_span, nrows, ncols)
% CELL_RECT Compute the [x y w h] (figure-normalized) rectangle of a grid
% cell (or multi-cell span) within grid_rect = [x y w h] of the WHOLE grid.
% Shared geometry math for the compass tiles, their backgrounds, and the
% group letters, so all three agree exactly on where each cell sits.
cell_w = grid_rect(3) / ncols;
cell_h = grid_rect(4) / nrows;

x = grid_rect(1) + (col_start - 1) * cell_w;
y_top = grid_rect(2) + grid_rect(4) - (row_start - 1) * cell_h;
w = col_span * cell_w;
h = row_span * cell_h;
y = y_top - h;

r = [x, y, w, h];
end

%% ------------------------------------------------------------------------
function add_group_label(fig, grid_rect, row, col, nrows, ncols, letter, cfg)
% ADD_GROUP_LABEL Draw a bold group letter at the top-left corner of the
% given grid cell.
r = cell_rect(grid_rect, row, col, 1, 1, nrows, ncols);
x_left = r(1);
y_top = r(2) + r(4);

% Inset 0.05 in from the group's top-left corner. The tiles meet edge to
% edge, so a group letter cannot sit above its group the way other panel
% letters do; it sits in the group's own corner, the same inset every time.
fpos = get(fig, 'Position');   % inches (new_paper_figure)
dx = 0.05 / fpos(3);  dy = 0.04 / fpos(4);
annotation(fig, 'textbox', [x_left + dx, y_top - dy - 0.03, 0.04, 0.03], ...
    'String', letter, ...
    'FontName', cfg.visualization.font.family, ...
    'FontSize', cfg.visualization.font.panel_letter_size, ...
    'FontWeight', 'bold', 'Tag', 'panel_letter', ...
    'EdgeColor', 'none', ...
    'FitBoxToText', 'on', ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'top', ...
    'Margin', 0);
end

%% ------------------------------------------------------------------------
function add_arrow_legend(fig, grid_rect, strip_height_norm, cfg)
% ADD_ARROW_LEGEND Draw the fT4B/fT3B arrow key in the white strip reserved
% above the compass grid: a short arrow in each compass arrow color followed
% by its label, the pair centered horizontally over the grid.
%
% Deliberately NOT a MATLAB legend() on a dummy axes. A legend recomputes its
% own box geometry from its content/font/columns and does not reliably keep a
% Position you assign (see copy_panel_g, where the Panel G legend needed a
% Location reassignment plus a manual height bump to behave) -- the same
% class of re-solving geometry this composite avoids everywhere else. Drawn
% annotations have a fixed numeric [x y] and cannot be re-solved.
%
% annotation('arrow', ...) is used rather than a line in an axes precisely
% BECAUSE annotations always render in the figure-level overlay above every
% axes (the quirk add_group_background has to work around): here that is the
% wanted behavior, and it also gives a real arrowhead matching the compass
% arrows without hand-building one from patch vertices.
%
% Colors come from config_compass_plot -- the SAME source create_compass_plot
% draws the real arrows from -- so the key cannot drift out of sync with the
% arrows it describes.
compass_cfg = config_compass_plot();

% Stroke weight of the key's arrows = the weight the REAL compass arrows end
% up at inside a tile: config_compass_plot's arrow_linewidth, times the same
% line_scale copy_compass_panel applies when shrinking a full-page panel down
% to tile size. Deriving it (rather than hardcoding a number that merely looks
% close) keeps the key matched to the arrows if either factor is retuned.
arrow_linewidth_in_tile = compass_cfg.plot.arrow_linewidth * compass_tile_line_scale();

% Italic, as fT4B / fT3B are in every other figure.
entries = { ...
    '{\itfT4}', compass_cfg.colors.T4_arrow; ...
    '{\itfT3}', compass_cfg.colors.T3_arrow ...
};

% Vertical center of the key. The strip occupies the top strip_height_norm of
% the figure (everything below belongs to the grid); the key is centered in
% the UPPER part of it, leaving a clear breathing gap between the key and the
% first row of tinted tiles rather than splitting the whitespace evenly.
y_center = 1 - strip_height_norm * 0.40;

% Per-entry geometry, in figure-normalized width. arrow_len is sized to read
% as an arrow at print size without dominating the label next to it.
% arrow_label_gap must stay clearly SMALLER than entry_gap, or each label
% reads as equally close to both arrows instead of binding to its own.
arrow_len = 0.045;
arrow_label_gap = 0.005;   % arrow tip -> start of its label
label_width = 0.062;       % room for "fT4B"/"fT3B" at tick_size; FitBoxToText is off, so a longer label would need this widened
entry_gap = 0.055;         % gap between the fT4B entry and the fT3B entry

entry_width = arrow_len + arrow_label_gap + label_width;
total_width = numel(entries(:,1)) * entry_width + (numel(entries(:,1)) - 1) * entry_gap;
x = grid_rect(1) + grid_rect(3)/2 - total_width/2;   % centered over the grid

for i = 1:size(entries, 1)
    label_str = entries{i, 1};
    color = entries{i, 2};

    annotation(fig, 'arrow', [x, x + arrow_len], [y_center, y_center], ...
        'Color', color, ...
        'LineWidth', arrow_linewidth_in_tile, ...
        'HeadStyle', 'vback2', ...
        'HeadLength', 6, ...
        'HeadWidth', 6);

    % Label styling matches the OTHER legends in this figure family (Panel G's
    % legend just below, and Figure 10's): family font, tick_size (the size
    % legends key off -- not label_size, even though the two are equal today),
    % normal weight, cfg's label color, no box. Panel/group letters stay the
    % only bold text in the figure.
    annotation(fig, 'textbox', ...
        [x + arrow_len + arrow_label_gap, y_center - strip_height_norm/2, label_width, strip_height_norm], ...
        'String', label_str, 'Interpreter', 'tex', ...
        'FontName', cfg.visualization.font.family, ...
        'FontSize', cfg.visualization.font.tick_size, ...
        'FontWeight', 'normal', ...
        'Color', cfg.visualization.colors.labels, ...
        'EdgeColor', 'none', ...
        'FitBoxToText', 'off', ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', ...
        'Margin', 0);

    x = x + entry_width + entry_gap;
end
end

%% ------------------------------------------------------------------------
function add_group_background(fig, grid_rect, row_start, col_start, row_span, col_span, nrows, ncols, color)
% ADD_GROUP_BACKGROUND Draw a solid rectangle covering the FULL nominal grid
% cell(s) spanning [row_start, row_start+row_span) x [col_start, col_start+col_span).
% Used for the per-tile background (row_span=col_span=1 in the current caller).
%
% Uses a plain axes + fill patch (NOT annotation('rectangle',...)): MATLAB
% annotations always render in a figure-level overlay layer ABOVE every
% axes regardless of creation order, so an annotation "behind" the compass
% axes actually painted OVER it, hiding all compass content entirely
% (confirmed by direct test). A regular axes respects fig.Children order
% instead, but that order is FRONT-TO-BACK (Children(1) is frontmost, the
% opposite of what "created first" suggests) -- so a plain axes created
% before the compass axes still rendered ON TOP (also confirmed by direct
% test) until explicitly pushed to the back via uistack below.
r = cell_rect(grid_rect, row_start, col_start, row_span, col_span, nrows, ncols);

bg_ax = axes('Parent', fig, 'Units', 'normalized', 'Position', r);
fill(bg_ax, [0 1 1 0], [0 0 1 1], color, 'EdgeColor', 'none');
bg_ax.Visible = 'off';
bg_ax.XLim = [0 1];
bg_ax.YLim = [0 1];
uistack(bg_ax, 'bottom');   % fig.Children is front-to-back; push behind everything
end

%% ------------------------------------------------------------------------
function add_axes_letter(fig, ax, letter, cfg)
% ADD_AXES_LETTER Panel G's letter, beside G's top-left corner.
%
% A deliberate exception to place_panel_letters' rule (letter ABOVE the
% panel's outer box), since 2026-12-04. Above-the-box put G 0.75 in left of
% the plot and in its own strip between row E and G, reading as detached.
% Here it takes the x the rule gives (the left edge of G's outer box, i.e.
% the "PAR" label's column) but drops to the plot box's top, where that
% column is empty. That also frees the strip above G for G's own height.
L = place_panel_letters(fig, {letter, ax}, cfg);
L.Units = 'normalized';
ax_top = ax.Position(2) + ax.Position(4);
L.Position(2) = ax_top - L.Position(4);
end

%% ------------------------------------------------------------------------
function add_diagonal_hatch(ax, fig, band, ax_pos_norm, cfg)
% ADD_DIAGONAL_HATCH Faint 45 deg stripes across Panel G's PAR band, so the
% band reads as a region rather than a flat gray block (since 2026-12-04).
% band = the rectangle's [x y w h] in data units (y on a log axis).
% Stripes are spaced and angled in PHYSICAL inches, so they stay at 45 deg
% whatever G's aspect; each is a straight two-point line, which a log axis
% also draws straight. Drawn behind the frame and the points.
spacing_in = 0.07;
stripe_gray = [0.62 0.62 0.62];

fpos = get(fig, 'Position');                       % inches
ax_w_in = ax_pos_norm(3) * fpos(3);
ax_h_in = ax_pos_norm(4) * fpos(4);
xl = ax.XLim;  yl = log10(ax.YLim);
to_in   = @(x, y) deal((x - xl(1)) / diff(xl) * ax_w_in, (log10(y) - yl(1)) / diff(yl) * ax_h_in);
from_in = @(u, v) deal(xl(1) + u / ax_w_in * diff(xl), 10 .^ (yl(1) + v / ax_h_in * diff(yl)));

[u0, v0] = to_in(band(1), band(2));
[u1, v1] = to_in(band(1) + band(3), band(2) + band(4));
hold(ax, 'on');
for c = (u0 - (v1 - v0)) : spacing_in : u1
    % Line u - v = c - v0, clipped to the band's box [u0,u1] x [v0,v1].
    ua = max(u0, c);            ub = min(u1, c + (v1 - v0));
    if ub <= ua, continue; end
    va = v0 + (ua - c);         vb = v0 + (ub - c);
    [xa, ya] = from_in(ua, va);  [xb, yb] = from_in(ub, vb);
    h = plot(ax, [xa xb], [ya yb], '-', 'Color', stripe_gray, 'LineWidth', cfg.visualization.line_width, ...
        'HandleVisibility', 'off', 'Tag', 'par_band_hatch');
    uistack(h, 'bottom');
end
% Keep the gray fill patch behind the stripes.
uistack(findobj(ax, 'Type', 'patch'), 'bottom');
end

