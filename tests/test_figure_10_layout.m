% TEST_FIGURE_10_LAYOUT
% Layout invariants for Figure 10 and its two supplementary siblings, checked
% against the generated .fig files.
%
% Figures S4 and S5 are the same layout at the high-intrathyroidal and
% high-extrathyroidal conversion tiers, and analyze_tier_frequency_response
% draws it unnumbered at any tier. All are checked here, because the magnitude
% ceiling and the no-clipping guard are both sensitive to which Monte Carlo
% sample is drawn -- a change that suits the balanced sample can still clip
% another tier's data. Anything not generated is skipped rather than failed.
%
% WHY THIS EXISTS. Every property asserted here was broken at least once while
% Figure 10 was being built, and each time the only thing that caught it was
% looking at the PNG. They are cheap to check and expensive to notice by eye:
%
%   - panel letters silently rendered at the config's TITLE size (9 pt) rather
%     than the 12 pt every other composite uses
%   - magnitude axes auto-scaled to 10^5, three empty decades above a system
%     that has no gain
%   - a y-tick pass that contracted the axis to its ticks and clipped the data
%   - right-column panel letters landing above the LEFT column's panels
%   - font scaling that made this figure's type 59% larger than its neighbours
%
% These are regression guards, not a check that the figure is CORRECT. Nothing
% here looks at the curves; that is what figure_10_metrics.csv is for.
%
% Requires generated figures: run reproduce_paper(Figures=["10" "S4" "S5"])
% first. The two utility rows additionally
% need regenerate_tier_frequency_response from workflows/utilities/reference/
% (written to outputs/exploratory/ since 2026-12-04). Anything
% not generated is skipped rather than failed, so the test is still useful when
% only one figure has been re-run.
%
% Usage:
%   run('tests/test_figure_10_layout.m')

% NOTE: no `clear` here. This script loops over several figures, so clearing
% would wipe the loop counter and the running pass/fail tallies -- the other
% tests in this folder each clear at the top and must therefore be run in
% separate MATLAB processes. Variables are initialised explicitly instead.
clc;
fprintf('=== Figure 10 layout invariants ===\n\n');

n_pass = 0; n_fail = 0; n_skip = 0;

% Anchor output paths to the REPO ROOT, not to the working directory. run()
% executes a script with the working directory set to that script's own folder,
% so a path relative to cwd resolves as tests/outputs/... and every
% figure is reported missing -- the test then passes vacuously by skipping
% everything. Deriving the root from this file's own location makes the test
% behave the same however it is invoked.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

% {label, output subfolder, file basename}. Figures 9, S4 and S5 are the paper
% figures; the two tier rows are the same layout drawn unnumbered by
% analyze_tier_frequency_response and are optional.
figures_under_test = { ...
    'Figure 10  (balanced)', 'figure_10', ...
        'Figure_10'; ...
    'Figure S4 (intra)',    'figure_s4', ...
        'Figure_S4'; ...
    'Figure S5 (extra)',    'figure_s5', ...
        'Figure_S5'; ...
    'Tier util (intra)',    fullfile('exploratory', 'tier_frequency_response_intra'), ...
        'Tier_frequency_response_intra'; ...
    'Tier util (extra)',    fullfile('exploratory', 'tier_frequency_response_extra'), ...
        'Tier_frequency_response_extra' };

for fi = 1:size(figures_under_test, 1)
    fig_label  = figures_under_test{fi,1};
    fig_folder = figures_under_test{fi,2};
    fig_base   = figures_under_test{fi,3};

fig_path = fullfile(repo_root, 'outputs', fig_folder, [fig_base '.fig']);
if ~exist(fig_path, 'file')
    fig_path = fullfile(repo_root, 'outputs', fig_folder, [fig_base '.fig']);
end
if ~exist(fig_path, 'file')
    fprintf('SKIP %s: no generated %s.fig found.\n\n', fig_label, fig_base);
    n_skip = n_skip + 1;
    continue;
end
fprintf('--- %s\nReading: %s\n', fig_label, fig_path);

f = openfig(fig_path, 'invisible');
cleanup = onCleanup(@() close(f));

ax  = findall(f, 'Type', 'axes');
box = findall(f, 'Type', 'textboxshape');

% checkcode flags the end+1 growth in the checks below now that they sit inside
% the per-figure loop. Left as is deliberately: each of these arrays holds at
% most twelve elements and is rebuilt once per figure, so preallocating buys
% nothing measurable and would put a length declaration between each check and
% what it asserts.
results = {};   % {name, passed, detail}

%% 1. Twelve panels, six rows by two columns
n_ax = numel(ax);
results(end+1,:) = {'12 panels present', n_ax == 12, sprintf('found %d', n_ax)};

%% 2. Twelve panel letters, A-L
letters = {};
for k = 1:numel(box)
    s = get(box(k), 'String');
    if ischar(s) && numel(s) <= 2, letters{end+1} = s; end %#ok<SAGROW>
end
expected = arrayfun(@(c) char(c), 'A':'L', 'UniformOutput', false);
results(end+1,:) = {'letters A-L present', ...
    isempty(setdiff(expected, letters)) && numel(letters) == 12, ...
    sprintf('found %d: %s', numel(letters), strjoin(sort(letters), ''))};

%% 3. Panel letters at the paper's panel-letter size (10 pt since 2026-12-04)
% Regression: these read cfg.visualization.font.title_size (9 pt) at one point,
% which is the size of a column TITLE, not of a panel letter.
cfg = config_pbk_analysis();
letter_pts = [];
for k = 1:numel(box)
    s = get(box(k), 'String');
    if ischar(s) && numel(s) <= 2, letter_pts(end+1) = get(box(k), 'FontSize'); end %#ok<SAGROW>
end
results(end+1,:) = {'panel letters at panel_letter_size', ...
    ~isempty(letter_pts) && all(abs(letter_pts - cfg.visualization.font.panel_letter_size) < 0.01), ...
    sprintf('sizes: %s', mat2str(unique(letter_pts)))};

%% 4. Axis type is the shared 8 pt, NOT scaled
% Regression: a font_scale of 1.59 was applied here on the theory that a
% narrower raster is enlarged more when placed. Every composite is 6.93 in
% wide and placed at a common width, so they all shrink alike and 8 pt is 8 pt.
tick_pts = arrayfun(@(a) get(a, 'FontSize'), ax);
results(end+1,:) = {'tick labels are 8 pt', ...
    all(abs(tick_pts - 8) < 0.01), sprintf('sizes: %s', mat2str(unique(tick_pts)))};

%% 5. Figure is the paper width (6.93 in, every figure)
% Identical across all three: they are placed at a common width in the
% manuscript, so a difference here would make one figure's type read smaller
% than its siblings'.
set(f, 'Units', 'inches'); fpos = get(f, 'Position');
results(end+1,:) = {'width is the paper width', ...
    abs(fpos(3) - cfg.visualization.figure_width_in) < 0.01, sprintf('%.2f in', fpos(3))};

%% 6. Figure fits the height limit (8.75 in)
% Six rows only fit because rows 1-5 have no x-axis.
results(end+1,:) = {'height within the page limit', ...
    fpos(4) <= cfg.visualization.figure_max_height_in + 1e-9, sprintf('%.2f in', fpos(4))};

%% 7. Magnitude axes are capped at 100%
% Regression: auto-scaling gave A and E a 10^5 ceiling. The system is a
% low-pass filter with no gain, so a ceiling far above 100% of steady state
% implies headroom that cannot be used. The limit sits slightly above the 10^2
% tick so the one curve with DC gain 102.65% is not clipped.
mag_tops = [];
for k = 1:numel(ax)
    if strcmp(get(ax(k), 'YScale'), 'log')
        yl = ylim(ax(k)); mag_tops(end+1) = yl(2); %#ok<SAGROW>
    end
end
results(end+1,:) = {'magnitude axes top out near 100%', ...
    ~isempty(mag_tops) && all(mag_tops >= 100) && all(mag_tops <= 200), ...
    sprintf('tops: %s', mat2str(round(mag_tops)))};

%% 8. No axis clips its own data
% Regression: an early y-tick pass set ylim to the tick range rather than
% growing the ticks to cover the data, cutting curves off in four panels.
clipped = {};
for k = 1:numel(ax)
    yl = ylim(ax(k));
    ln = findall(ax(k), 'Type', 'line');
    for j = 1:numel(ln)
        yd = get(ln(j), 'YData');
        yd = yd(isfinite(yd));
        if isempty(yd), continue; end
        % The circadian reference line spans the axis by construction; skip it.
        if numel(yd) <= 2, continue; end
        if min(yd) < yl(1) * 0.999 || max(yd) > yl(2) * 1.001
            clipped{end+1} = sprintf('axes %d', k); %#ok<SAGROW>
            break;
        end
    end
end
results(end+1,:) = {'no panel clips its data', isempty(clipped), ...
    sprintf('clipped: %s', strjoin(unique(clipped), ', '))};

%% 9. Only the bottom row carries x tick labels
% The shared frequency axis is what makes six rows fit; if a regression
% restores per-row labels the figure will silently overrun the page.
labelled = 0;
for k = 1:numel(ax)
    if ~isempty(get(ax(k), 'XTickLabel')), labelled = labelled + 1; end
end
results(end+1,:) = {'x tick labels on bottom row only', labelled == 2, ...
    sprintf('%d axes labelled, expected 2', labelled)};

%% 10. Each panel letter sits nearer its OWN panel than any other
% Regression: the right column's letters were placed with the left column's
% offset and landed just past the LEFT panels' right edge, reading as though
% they belonged to the wrong column.
ax_lefts = zeros(numel(ax), 1);
for k = 1:numel(ax), p = get(ax(k), 'Position'); ax_lefts(k) = p(1); end
col_lefts = unique(round(ax_lefts * 1000) / 1000);
misplaced = {};
for k = 1:numel(box)
    s = get(box(k), 'String');
    if ~ischar(s) || numel(s) > 2, continue; end
    p = get(box(k), 'Position');
    [~, nearest] = min(abs(col_lefts - p(1)));
    % The letter must be LEFT of the column it belongs to, and closer to that
    % column's edge than to the other's.
    if p(1) > col_lefts(nearest)
        misplaced{end+1} = s; %#ok<SAGROW>
    end
end
results(end+1,:) = {'letters sit left of their own panel', isempty(misplaced), ...
    sprintf('misplaced: %s', strjoin(misplaced, ','))};

%% 11. One line key per column, with the 10^-2 gridline between its words
% The columns use different hues, so a key on the T4 column alone leaves the
% T3 traces unlabelled (the case until 2026-12-11). The gridline must fall in
% the white space ('All | THBPs'), not through a letter.
key = findall(f, 'Type', 'text', 'Tag', 'thbp_key');
key_cols = []; struck = {};
for k = 1:numel(key)
    key_ax = ancestor(key(k), 'axes');
    p = get(key_ax, 'Position');
    [~, key_cols(end+1)] = min(abs(col_lefts - p(1))); %#ok<SAGROW>
    e = get(key(k), 'Extent');
    if e(1) < 1e-2 && e(1) + e(3) > 1e-2
        struck{end+1} = get(key(k), 'String'); %#ok<SAGROW>
    end
end
results(end+1,:) = {'one line key in each column', ...
    isequal(sort(key_cols), [1 1 1 1 2 2 2 2]), ...
    sprintf('key word columns: %s', mat2str(sort(key_cols)))};
results(end+1,:) = {'gridline misses the key text', ...
    ~isempty(key) && isempty(struck), sprintf('struck: %s', strjoin(struck, ', '))};

%% Report for this figure
for i = 1:size(results, 1)
    if results{i,2}
        fprintf('  PASS  %s\n', results{i,1});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %s  (%s)\n', results{i,1}, results{i,3});
        n_fail = n_fail + 1;
    end
end
fprintf('\n');

clear cleanup;   % closes f before the next figure is opened
end

%% Report
fprintf('=== %d passed, %d failed, %d not generated ===\n', n_pass, n_fail, n_skip);
if n_fail > 0
    fprintf('TEST_FIGURE_10_LAYOUT: FAIL\n');
elseif n_pass == 0
    fprintf('TEST_FIGURE_10_LAYOUT: SKIP (Figure 10 not generated)\n');
else
    fprintf('TEST_FIGURE_10_LAYOUT: PASS\n');
end
