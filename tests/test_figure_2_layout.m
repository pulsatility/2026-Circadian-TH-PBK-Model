% TEST_FIGURE_2_LAYOUT
% Layout invariants for the Figure 2 composite, checked against the generated
% .fig -- focused on the fT4B/fT3B arrow legend added on 2026-08-26 and on the
% grid geometry that legend is not allowed to disturb.
%
% WHY THIS EXISTS. The legend lives in a strip that is ADDED to the canvas
% height, with the compass grid's top pushed down to match. The failure mode
% that motivated the design is silent: carve the strip out of the existing
% height instead of adding to it, or forget to push the grid down, and the
% figure still generates, still looks broadly right in a thumbnail, and every
% one of the 20 compass tiles is quietly smaller (or overlapped by the key).
% Cell size is checked in PHYSICAL INCHES for that reason -- a normalized
% check cannot see the difference, since the cells stay the same FRACTION of
% a taller canvas either way.
%
% The arrow colors are asserted against config_compass_plot, the same source
% create_compass_plot draws the real arrows from, so this fails if the key
% and the arrows it describes ever drift apart.
%
% These are regression guards, not a check that the figure is CORRECT.
% Nothing here looks at the Bode results behind the compasses.
%
% Requires a generated Figure 2: run reproduce_paper(Figures="2") first. If it has not been generated the test SKIPS rather than failing, so
% it stays useful on a clone where the analysis has not been run.
%
% Usage:
%   run('tests/test_figure_2_layout.m')

clear; clc;
fprintf('=== Figure 2 layout invariants ===\n\n');

% Anchor to the REPO ROOT, not the working directory: run() sets cwd to this
% script's own folder, so a cwd-relative path resolves as tests/workflows/...
% and the figure is reported missing -- the test would then pass vacuously by
% skipping. (Same reasoning as test_figure_9_layout.)
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

fig_path = fullfile(repo_root, 'outputs', 'figure_2', 'Figure_2_combined.fig');
if ~exist(fig_path, 'file')
    fig_path = fullfile(repo_root, 'outputs', 'figure_2', 'Figure_2_combined.fig');
end
if ~exist(fig_path, 'file')
    % A skip must NOT use `return`: a MATLAB script that returns exits with
    % status 0 and the runner records a pass. Print and let the script run off
    % its end with no checks recorded, which reports as a skip below.
    fprintf('SKIP: no generated Figure_2_combined.fig found.\n');
    fprintf('      Run generate_figure_2 from workflows/ first.\n');
    fprintf('TEST_FIGURE_2_LAYOUT: SKIP\n');
else

% Refuse to assert against an artifact older than the code that produces it.
% This test spent weeks green-then-red against an outputs/figure_2 .fig that
% predated generate_figure_2 -- the staleness masked how far the real geometry
% had drifted (the stale figure measured 1.319 in where fresh output measures
% 1.201). A layout guard that reads a stale artifact is checking history, not
% the code, so make that a loud failure instead of a silent one.
gen_src = fullfile(repo_root, 'lib', 'visualization', 'generate_figure_2.m');
fig_info = dir(fig_path);
gen_info = dir(gen_src);
if ~isempty(gen_info) && fig_info.datenum < gen_info.datenum
    error(['Figure_2_combined.fig (%s) is OLDER than generate_figure_2.m ' ...
           '(%s).\nRegenerate it before running this test:\n' ...
           '    matlab -batch "setup_paths; generate_figure_2()"'], ...
          datestr(fig_info.datenum, 'yyyy-mm-dd HH:MM'), ...
          datestr(gen_info.datenum, 'yyyy-mm-dd HH:MM'));
end

fprintf('Reading: %s\n\n', fig_path);
f = openfig(fig_path, 'invisible');
% Closed explicitly at the end rather than via onCleanup: the figure handle
% lives in the script's own workspace, and an onCleanup destructor firing
% after that workspace is torn down finds `f` already gone and warns
% "Invalid figure handle". The runner also calls `close all force` between
% tests, so a throw below cannot leak the figure either.

compass_cfg = config_compass_plot();

arrows = findall(f, 'Type', 'arrowshape');
boxes  = findall(f, 'Type', 'textboxshape');
ax     = findall(f, 'Type', 'axes');

results = {};   % {name, passed, detail}

%% 1. Exactly two legend arrows
% One per hormone. More than two means a stale annotation was left behind by
% an edit; zero means the legend silently stopped being drawn.
results(end+1,:) = {'two legend arrows present', numel(arrows) == 2, ...
    sprintf('found %d', numel(arrows))};

%% 2. Arrow colors match config_compass_plot's arrow colors exactly
% The whole point of a key is that its colors are the arrows' colors. Compared
% against the config rather than against hardcoded RGB, so retuning the arrow
% color in config_compass_plot updates both the arrows and this assertion
% together instead of putting them in conflict.
want = [compass_cfg.colors.T4_arrow; compass_cfg.colors.T3_arrow];
got  = zeros(numel(arrows), 3);
for k = 1:numel(arrows)
    got(k,:) = get(arrows(k), 'Color');
end
% Order of annotation handles is not guaranteed, so match as sets.
colors_ok = numel(arrows) == 2 && ...
    all(min(pdist2_local(want, got), [], 2) < 1e-6);
results(end+1,:) = {'arrow colors match compass arrow colors', colors_ok, ...
    sprintf('want %s / %s, got %s / %s', ...
        mat2str(want(1,:), 3), mat2str(want(2,:), 3), ...
        mat2str(got(1,:), 3), mat2str(got(min(2,end),:), 3))};

%% 3. Both hormone labels are present
label_strings = {};
for k = 1:numel(boxes)
    s = get(boxes(k), 'String');
    % The key's labels are TeX italic ('{\itfT4}') since 2026-12-04, without the B since 2026-12-16
    if ischar(s), label_strings{end+1} = regexprep(strtrim(s), '^\{\\it(\w+)\}$', '$1'); end %#ok<SAGROW>
end
has_labels = ismember('fT4', label_strings) && ismember('fT3', label_strings);
results(end+1,:) = {'fT4 and fT3 labels present', has_labels, ...
    sprintf('found: %s', strjoin(label_strings, ','))};

%% 4. Legend labels use the family's legend styling, not bold
% Regression: these were drawn bold in the first pass, which made them the
% only bold text in the figure besides the panel letters and read as a
% heading rather than as a key. Panel G's legend and Figure 10's are normal
% weight at tick_size; this must match them.
cfg = config_pbk_analysis();
legend_boxes = [];
for k = 1:numel(boxes)
    if ismember(regexprep(strtrim(get(boxes(k), 'String')), '^\{\\it(\w+)\}$', '$1'), {'fT4', 'fT3'})
        legend_boxes(end+1) = k; %#ok<SAGROW>
    end
end
weights = {}; sizes = [];
for k = legend_boxes
    weights{end+1} = get(boxes(k), 'FontWeight'); %#ok<SAGROW>
    sizes(end+1)   = get(boxes(k), 'FontSize');   %#ok<SAGROW>
end
style_ok = ~isempty(legend_boxes) && ...
    all(strcmp(weights, 'normal')) && ...
    all(abs(sizes - cfg.visualization.font.tick_size) < 0.01);
results(end+1,:) = {'legend labels are normal weight at tick_size', style_ok, ...
    sprintf('weights: %s, sizes: %s', strjoin(unique(weights), ','), mat2str(unique(sizes)))};

%% 5. The legend sits ABOVE every compass tile, not on top of one
% This is what "the strip is reserved space" means operationally. If the grid
% were not pushed down, the key would overlap row 1's tiles -- which still
% renders, just illegibly over a tinted background.
tile_ax = [];
for k = 1:numel(ax)
    if isempty(get(ax(k), 'XTick')) && ~isempty(get(ax(k), 'Children'))
        tile_ax(end+1) = k; %#ok<SAGROW>
    end
end
highest_tile_top = 0;
for k = tile_ax
    p = get(ax(k), 'Position');
    highest_tile_top = max(highest_tile_top, p(2) + p(4));
end
lowest_arrow_y = Inf;
for k = 1:numel(arrows)
    p = get(arrows(k), 'Position');   % [x y dx dy] normalized
    lowest_arrow_y = min(lowest_arrow_y, p(2));
end
results(end+1,:) = {'legend sits above all compass tiles', ...
    isfinite(lowest_arrow_y) && lowest_arrow_y > highest_tile_top, ...
    sprintf('arrow y=%.4f vs tallest tile top=%.4f', lowest_arrow_y, highest_tile_top)};

%% 6. Compass cells are square at width / 5 (1.386 in)
% THE key regression guard. Since 2026-12-04 the layout is set in inches:
% the grid is 5 cells across the full 6.93 in width and 4 cells tall, each
% cell exactly square, and the arrow-key strip and Panel G take the height
% that is left. Square cells are what the compass needs -- each axes locks a
% 1:1 data aspect, so a non-square cell only adds dead space around the
% circle (the old 7.09 in layout had 1.42 x 1.48 in cells). Because the
% cells are square, the aspect lock no longer shrinks Position, so Position
% width AND height both measure the cell.
%
% Expected value is a MEASURED constant, not recomputed from the generator's
% own constants: a derived expectation moves with the bug it should catch.
% If the layout is retuned on purpose, update it here deliberately.
set(f, 'Units', 'inches');
fpos = get(f, 'Position');
cell_in = zeros(numel(tile_ax), 2);
for i = 1:numel(tile_ax)
    pin = get(ax(tile_ax(i)), 'Position');
    cell_in(i,:) = [pin(3) * fpos(3), pin(4) * fpos(4)];
end
med_w = median(cell_in(:,1));
med_h = median(cell_in(:,2));
results(end+1,:) = {'20 compass tiles present', numel(tile_ax) == 20, ...
    sprintf('found %d', numel(tile_ax))};
expected_cell = 1.386;   % 6.93 in / 5 columns, measured 2026-12-04
results(end+1,:) = {'compass cells are square at width / 5', ...
    abs(med_w - expected_cell) < 0.02 && abs(med_h - expected_cell) < 0.02, ...
    sprintf('%.3f x %.3f in (expected %.3f square)', med_w, med_h, expected_cell)};

%% 7. Figure is the paper width and within the height limit
results(end+1,:) = {'width is the paper width', ...
    abs(fpos(3) - cfg.visualization.figure_width_in) < 0.01, sprintf('%.2f in', fpos(3))};
results(end+1,:) = {'height within the page limit', ...
    fpos(4) <= cfg.visualization.figure_max_height_in + 1e-9, sprintf('%.2f in', fpos(4))};

%% 8. Arrows are drawn over the grid, not cut by it
% allchild lists the front-most object first.
n_arrows_on_top = 0;
for k = tile_ax
    kids = allchild(ax(k));
    kids = kids(strcmp(get(kids, 'Type'), 'line'));
    front = sortrows(cell2mat(get(kids(1:2), 'Color')));
    n_arrows_on_top = n_arrows_on_top + (max(abs(front - sortrows(want)), [], 'all') < 1e-6);
end
results(end+1,:) = {'arrows sit above the grid in every tile', ...
    n_arrows_on_top == 20, sprintf('%d of 20 tiles', n_arrows_on_top)};

%% 9. Panel G: every point on the axis, every legend colour visible
% Phase differences were once left unwrapped (RB T4 influx/efflux at 25.5 h,
% off the [-12, 12] axis), and influx/efflux pairs that land on the same
% spot hid one colour under the other. See draw_split_circles.
cats = cfg.parameters.colors;
sc = findall(f, 'Type', 'scatter');
xs = [sc.XData];
results(end+1,:) = {'panel G points lie within [-12, 12] h', ...
    ~isempty(xs) && all(xs >= -12 & xs <= 12), sprintf('x in [%.2f, %.2f]', min(xs), max(xs))};
outlines = findall(f, 'Tag', 'split_circle_outline');
shown = [];
for s = sc', [~, k] = ismember(round(s.CData(1,:), 3), round(cats, 3), 'rows'); shown(end+1) = k; end %#ok<AGROW>
for o = outlines', shown = [shown, o.UserData]; end %#ok<AGROW>
missing = setdiff(1:size(cats, 1), shown);
results(end+1,:) = {'every panel G legend colour is visible', isempty(missing), ...
    sprintf('%d split circles; missing categories: %s', numel(outlines), mat2str(missing))};

%% Report
n_pass = 0; n_fail = 0;
for i = 1:size(results, 1)
    if results{i,2}
        fprintf('  PASS  %s\n', results{i,1});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %s  (%s)\n', results{i,1}, results{i,3});
        n_fail = n_fail + 1;
    end
end
fprintf('\n=== %d passed, %d failed ===\n', n_pass, n_fail);

% Fail by THROWING. A script that merely prints "FAIL" and ends returns status
% 0, and run_all_tests records it as a pass -- the exact way a test can sit
% green for months while checking nothing.
close(f);
if n_fail > 0
    error('testFigure2Layout:failures', ...
        'TEST_FIGURE_2_LAYOUT: %d of %d layout check(s) failed.', ...
        n_fail, n_pass + n_fail);
end
fprintf('TEST_FIGURE_2_LAYOUT: PASS\n');

end

%% ------------------------------------------------------------------------
function d = pdist2_local(A, B)
% Pairwise Euclidean distance between the rows of A and the rows of B.
% Local so the test does not depend on the Statistics Toolbox for a
% three-column color comparison.
d = zeros(size(A,1), size(B,1));
for i = 1:size(A,1)
    for j = 1:size(B,1)
        d(i,j) = norm(A(i,:) - B(j,:));
    end
end
end
